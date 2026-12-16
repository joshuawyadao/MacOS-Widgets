import Darwin
import Foundation
import Security

struct SetupError: LocalizedError {
    let errorDescription: String?
    init(_ message: String) { errorDescription = message }
}

struct AppIdentity: Equatable {
    let team: String
    let app: String
    let widget: String
    let group: String

    var recognizedSource: Bool {
        guard team.range(of: "^[A-Z0-9]{10}$", options: .regularExpression) != nil else { return false }
        let prefix = "io.desktopwidgets.personal.\(team.lowercased())"
        return (app == "\(prefix).app" && widget == "\(app).widgets" && group == "\(team).\(prefix).shared")
            || (app == "com.joshuawyadao.DesktopWidgets" && widget == "\(app).Widgets"
                && group == "\(team).com.joshuawyadao.desktop-widgets")
    }

    static func payload(_ info: [String: Any]) throws -> Self {
        guard let team = info["PayloadTeam"] as? String, let app = info["PayloadAppID"] as? String,
              let widget = info["PayloadWidgetID"] as? String, let group = info["PayloadGroup"] as? String
        else { throw SetupError("Download a new copy of Install Desktop Widgets.") }
        return Self(team: team, app: app, widget: widget, group: group)
    }
}

struct InstalledProduct: Equatable {
    let identity: AppIdentity
    let build: Int
    let version: String
    let isRelease: Bool

    static func inspect(_ url: URL, requireRelease: Bool = false) throws -> Self {
        let invalid = SetupError("Couldn’t verify \(url.lastPathComponent) and its widget extension. Keep your existing app and check the download.")
        func inspectBundle(_ bundle: URL) throws -> (String, String, String, [String: Any]) {
            var code: SecStaticCode?
            var requirement: SecRequirement?
            var signing: CFDictionary?
            let rule = requireRelease
                ? "anchor apple generic and certificate leaf[field.1.2.840.113635.100.6.1.13] exists"
                : "anchor apple generic"
            guard SecStaticCodeCreateWithPath(bundle as CFURL, [], &code) == errSecSuccess, let code,
                  SecRequirementCreateWithString(rule as CFString, [], &requirement) == errSecSuccess,
                  SecStaticCodeCheckValidity(code, SecCSFlags(rawValue: kSecCSCheckAllArchitectures), requirement) == errSecSuccess,
                  SecCodeCopySigningInformation(code, SecCSFlags(rawValue: kSecCSSigningInformation), &signing) == errSecSuccess,
                  let metadata = signing as? [String: Any],
                  let team = metadata[kSecCodeInfoTeamIdentifier as String] as? String,
                  let identifier = metadata[kSecCodeInfoIdentifier as String] as? String,
                  let entitlements = metadata[kSecCodeInfoEntitlementsDict as String] as? [String: Any],
                  let groups = entitlements["com.apple.security.application-groups"] as? [String],
                  let info = metadata[kSecCodeInfoPList as String] as? [String: Any],
                  let group = info["WidgetThemeAppGroupIdentifier"] as? String,
                  group.hasPrefix(team + "."), groups == [group], info["CFBundleIdentifier"] as? String == identifier
            else { throw invalid }
            return (team, identifier, group, info)
        }
        let (team, app, group, info) = try inspectBundle(url)
        let (widgetTeam, widget, widgetGroup, ext) = try inspectBundle(url.appendingPathComponent("Contents/PlugIns/DesktopWidgetsExtension.appex"))
        let release = info["DesktopWidgetsDistributionChannel"] as? String == "developer-id"
        guard team == widgetTeam, group == widgetGroup, !requireRelease || release,
              let version = info["CFBundleShortVersionString"] as? String,
              let number = info["CFBundleVersion"] as? String, let build = Int(number),
              ext["CFBundleVersion"] as? String == number, ext["CFBundleShortVersionString"] as? String == version
        else { throw invalid }
        return Self(identity: AppIdentity(team: team, app: app, widget: widget, group: group),
                    build: build, version: version, isRelease: release)
    }
}

struct Upgrade: Equatable {
    let destination: URL
    let previous: InstalledProduct?
    let incoming: InstalledProduct
    var identityChanged: Bool { previous.map { $0.identity != incoming.identity } ?? false }

    static func discover(home: URL, system: URL, incoming: InstalledProduct,
                         inspect: (URL) throws -> InstalledProduct) throws -> Self {
        let user = home.appendingPathComponent("Applications", isDirectory: true)
        let candidates = [user, system].flatMap { folder in
            ["Desktop Widgets.app", "DesktopWidgets.app"].map { folder.appendingPathComponent($0, isDirectory: true) }
        }
        let existing = try candidates.filter { url in
            var details = stat()
            if lstat(url.path, &details) != 0 {
                guard errno == ENOENT else { throw SetupError("Couldn’t check the existing Applications folders.") }
                return false
            }
            guard details.st_mode & S_IFMT == S_IFDIR else {
                throw SetupError("An unexpected file or link is using the Desktop Widgets name. Check Applications before trying again.")
            }
            return true
        }
        guard existing.count <= 1 else {
            throw SetupError("There are multiple copies of Desktop Widgets. Keep the one you use in Applications and archive the other before trying again.")
        }
        let destination = existing.first ?? candidates[0]
        let previous = try existing.first.map(inspect)
        if let previous {
            guard previous.identity == incoming.identity || previous.identity.recognizedSource else {
                throw SetupError("The app in Applications isn’t a recognized Desktop Widgets installation. It was left in place.")
            }
            if previous.isRelease && (previous.version.compare(incoming.version, options: .numeric) == .orderedDescending
                || (previous.version == incoming.version && previous.build > incoming.build)) {
                throw SetupError("A newer version is already installed. Open Desktop Widgets from Applications.")
            }
        }
        return Self(destination: destination, previous: previous, incoming: incoming)
    }

    func appearance(home: URL) throws -> [String: String] {
        guard let old = previous?.identity, old.group != incoming.identity.group, old.recognizedSource else { return [:] }
        let file = home.appendingPathComponent("Library/Group Containers/\(old.group)/Library/Preferences/\(old.group).plist")
        guard file.resolvingSymlinksInPath().path == file.standardizedFileURL.path else {
            throw SetupError("The old appearance file is in an unexpected location.")
        }
        let attrs = try FileManager.default.attributesOfItem(atPath: file.path)
        guard attrs[.type] as? FileAttributeType == .typeRegular,
              let size = attrs[.size] as? NSNumber, size.intValue <= 1_048_576,
              let preferences = try PropertyListSerialization.propertyList(from: Data(contentsOf: file), format: nil) as? [String: Any]
        else { throw SetupError("The old appearance file couldn’t be read.") }
        return AppearanceTransfer.choices(in: preferences)
    }

    static func ditto(_ arguments: [String]) throws {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/ditto")
        process.arguments = arguments
        try process.run()
        process.waitUntilExit()
        guard process.terminationStatus == 0 else { throw SetupError("Couldn’t prepare the app or backup. Check available disk space and try again.") }
    }

    func backup(home: URL) throws -> URL? {
        guard previous != nil else { return nil }
        let folder = home.appendingPathComponent("Library/Application Support/Desktop Widgets/Backups")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
        let archive = folder.appendingPathComponent("Desktop Widgets \(UUID().uuidString).zip")
        do {
            try Self.ditto(["-c", "-k", "--keepParent", destination.path, archive.path])
            return archive
        } catch {
            try? FileManager.default.removeItem(at: archive)
            throw error
        }
    }

    // Staging beside the destination keeps both names on one volume. On a
    // failed verification, swap back before the staging folder is discarded.
    func replace(staged: URL, verify: (URL) throws -> Void) throws {
        let flags = UInt32(previous == nil ? RENAME_EXCL : RENAME_SWAP)
        guard renamex_np(staged.path, destination.path, flags) == 0 else {
            throw SetupError("Couldn’t replace Desktop Widgets. Check Applications permissions and try again. Automatic refresh is off.")
        }
        do { try verify(destination) }
        catch {
            guard renamex_np(destination.path, staged.path, flags) == 0 else {
                throw SetupError("The installed app couldn’t be verified or restored. Check the Backups folder in Application Support/Desktop Widgets.")
            }
            throw error
        }
    }
}
