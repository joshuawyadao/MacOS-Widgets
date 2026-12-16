import Darwin
import Foundation

struct LegacyRefresh {
    private static let label = "io.desktopwidgets.automatic-refresh"
    let home: URL
    var launchctl: URL = URL(fileURLWithPath: "/bin/launchctl")
    private let files = FileManager.default

    init(home: URL) { self.home = home }

    private var root: URL { home.appendingPathComponent("Library/Application Support/Desktop Widgets/AutomaticRefresh") }
    private var agent: URL { home.appendingPathComponent("Library/LaunchAgents/\(Self.label).plist") }
    private var domain: String { "gui/\(getuid())" }
    private var service: String { "\(domain)/\(Self.label)" }

    enum Failure: LocalizedError {
        case busy, unsafeAgent, jobStillLoaded, unableToRemoveAgent, unableToLock, unableToInspect
        var errorDescription: String? {
            switch self {
            case .busy: "Desktop Widgets is still refreshing. Wait for it to finish, then try again."
            case .unsafeAgent: "The old refresh schedule differs from Desktop Widgets' expected schedule. It was left unchanged."
            case .jobStillLoaded: "The old automatic refresh is still active. It was left unchanged."
            case .unableToRemoveAgent: "The old refresh schedule could not be removed. Check file permissions, then try again."
            case .unableToLock: "Desktop Widgets could not protect this installation from the old refresh process."
            case .unableToInspect: "Desktop Widgets could not inspect the old refresh schedule."
            }
        }
    }

    func withLocks<T>(_ body: () throws -> T) throws -> T {
        try files.createDirectory(at: root, withIntermediateDirectories: true)
        let run = root.appendingPathComponent("run.lock")
        let manage = root.appendingPathComponent("manage.lock")
        try acquire(run)
        defer { release(run) }
        try acquire(manage)
        defer { release(manage) }
        return try body()
    }

    private func fileType(_ path: URL) throws -> mode_t? {
        var info = stat()
        if path.path.withCString({ lstat($0, &info) }) == 0 {
            return info.st_mode & mode_t(S_IFMT)
        }
        if errno == ENOENT { return nil }
        throw Failure.unableToInspect
    }

    private func unlinkFile(_ path: URL) throws {
        guard path.path.withCString({ unlink($0) }) == 0 else { throw Failure.unableToLock }
    }

    private func removeDirectory(_ path: URL) throws {
        guard path.path.withCString({ rmdir($0) }) == 0 else { throw Failure.unableToLock }
    }

    private func acquire(_ path: URL) throws {
        let pidFile = path.appendingPathComponent("owner.pid")
        do {
            try files.createDirectory(at: path, withIntermediateDirectories: false)
        } catch {
            guard try fileType(path) == mode_t(S_IFDIR) else { throw Failure.unableToLock }
            let ownerType = try fileType(pidFile)
            guard ownerType == nil || ownerType == mode_t(S_IFREG) else { throw Failure.unableToLock }
            let owner = (try? String(contentsOf: pidFile, encoding: .utf8)).flatMap { Int32($0.trimmingCharacters(in: .whitespacesAndNewlines)) }
            if let owner, owner > 0, kill(owner, 0) == 0 || errno == EPERM { throw Failure.busy }
            if owner == nil {
                let date = (try? files.attributesOfItem(atPath: path.path)[.modificationDate] as? Date) ?? .now
                if Date().timeIntervalSince(date) < 60 { throw Failure.busy }
            }
            // The source installer itself removes stale owner.pid before reclaiming the lock.
            if ownerType != nil { try unlinkFile(pidFile) }
            try removeDirectory(path)
            do { try files.createDirectory(at: path, withIntermediateDirectories: false) } catch { throw Failure.busy }
        }
        do { try String(getpid()).write(to: pidFile, atomically: false, encoding: .utf8) }
        catch { try? removeDirectory(path); throw Failure.unableToLock }
    }

    private func release(_ path: URL) {
        let pidFile = path.appendingPathComponent("owner.pid")
        guard (try? fileType(path)) == mode_t(S_IFDIR),
              (try? fileType(pidFile)) == mode_t(S_IFREG),
              let raw = try? String(contentsOf: pidFile, encoding: .utf8),
              raw.trimmingCharacters(in: .whitespacesAndNewlines) == String(getpid()) else { return }
        try? unlinkFile(pidFile)
        try? removeDirectory(path)
    }

    private func call(_ arguments: [String]) throws -> Int32 {
        let process = Process()
        process.executableURL = launchctl
        process.arguments = arguments
        process.standardOutput = FileHandle.nullDevice
        process.standardError = FileHandle.nullDevice
        do { try process.run() } catch { throw Failure.unableToInspect }
        process.waitUntilExit()
        return process.terminationStatus
    }

    private func isLoaded() throws -> Bool {
        switch try call(["print", service]) {
        case 0: return true
        case 113: return false
        default: throw Failure.unableToInspect
        }
    }

    private func validateAgent() throws {
        guard try fileType(agent) == mode_t(S_IFREG),
              let bytes = try? Data(contentsOf: agent),
              let plist = try? PropertyListSerialization.propertyList(from: bytes, format: nil) as? [String: Any],
              plist["Label"] as? String == Self.label,
              let argv = plist["ProgramArguments"] as? [String],
              argv.count == 2, argv[0] == "/bin/bash",
              argv[1] == home.appendingPathComponent("Library/Application Support/Desktop Widgets/Installer/Scripts/automatic-refresh.sh").path
        else { throw Failure.unsafeAgent }
    }

    func withDisabledSchedule<T>(_ body: () throws -> T) throws -> T {
        let hadAgent = try fileType(agent) != nil
        if hadAgent { try validateAgent() }
        // Removing the exact label also handles a loaded job whose plist was removed earlier.
        if try isLoaded() {
            let target = hadAgent ? agent.path : service
            _ = try call(["bootout", hadAgent ? domain : target] + (hadAgent ? [target] : []))
            guard try !isLoaded() else { throw Failure.jobStillLoaded }
        }
        if hadAgent {
            guard agent.path.withCString({ unlink($0) }) == 0 else { throw Failure.unableToRemoveAgent }
        }
        guard try fileType(agent) == nil, try !isLoaded() else { throw Failure.jobStillLoaded }
        // Keep it disabled if installation fails. Restoring a scheduled rebuild could
        // overwrite a successfully replaced Developer ID app after a late error.
        return try body()
    }
}
