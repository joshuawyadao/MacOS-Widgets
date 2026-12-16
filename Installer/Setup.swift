import AppKit

@main
@MainActor
struct Setup {
    static func main() {
        let app = NSApplication.shared
        app.setActivationPolicy(.regular)
        Task { @MainActor in
            app.activate(ignoringOtherApps: true)
            do { try await install() }
            catch { alert("Setup stopped", error.localizedDescription, button: "Close") }
            app.terminate(nil)
        }
        app.run()
    }

    @discardableResult
    private static func alert(_ title: String, _ message: String, button: String, cancel: Bool = false) -> Bool {
        let box = NSAlert()
        box.messageText = title
        box.informativeText = message
        box.addButton(withTitle: button)
        if cancel { box.addButton(withTitle: "Cancel").keyEquivalent = "\u{1b}" }
        return box.runModal() == .alertFirstButtonReturn
    }

    private static func install() async throws {
        let files = FileManager.default
        let home = files.homeDirectoryForCurrentUser
        let metadata = Bundle.main.infoDictionary ?? [:]
        let expected = try AppIdentity.payload(metadata)
        guard let zip = Bundle.main.url(forResource: "DesktopWidgets", withExtension: "zip"),
              let build = metadata["CFBundleVersion"] as? String, let number = Int(build),
              let version = metadata["CFBundleShortVersionString"] as? String
        else { throw SetupError("This download is incomplete. Please download Desktop Widgets again.") }
        let incoming = InstalledProduct(identity: expected, build: number, version: version, isRelease: true)
        func discover() throws -> Upgrade {
            try Upgrade.discover(home: home, system: URL(fileURLWithPath: "/Applications", isDirectory: true),
                                 incoming: incoming, inspect: { try InstalledProduct.inspect($0) })
        }
        let plan = try discover()
        let updating = plan.previous != nil
        var detail = updating
            ? "Setup will quit Desktop Widgets, save a backup, turn off the old automatic refresh and update the app in place. Leave your widgets on the desktop."
            : "Setup will put Desktop Widgets in your Applications folder and turn off any old Desktop Widgets refresh schedule."
        if plan.identityChanged {
            detail += "\n\nThis copy uses a different app identity. Setup will try to copy your appearance choices locally. If macOS asks, allow access to the old app’s data to bring them over.\n\nYou may need to add widgets again, choose your city and allow Calendar access. Take a screenshot of your layout first."
        }
        guard alert(updating ? "Update Desktop Widgets?" : "Install Desktop Widgets?", detail,
                    button: updating ? "Update" : "Install", cancel: true) else { return }

        let parent = plan.destination.deletingLastPathComponent()
        try files.createDirectory(at: parent, withIntermediateDirectories: true)
        let temporary = parent.appendingPathComponent(".desktop-widgets-\(UUID().uuidString)", isDirectory: true)
        try files.createDirectory(at: temporary, withIntermediateDirectories: false, attributes: [.posixPermissions: 0o700])
        defer { try? files.removeItem(at: temporary) }
        let staged = temporary.appendingPathComponent("DesktopWidgets.app", isDirectory: true)
        try Upgrade.ditto(["-x", "-k", zip.path, temporary.path])
        func verify(_ app: URL) throws {
            guard try InstalledProduct.inspect(app, requireRelease: true) == incoming else {
                throw SetupError("The app doesn’t match this installer. Download a new copy and try again.")
            }
        }
        try verify(staged)

        let refresh = LegacyRefresh(home: home)
        var arguments: [String] = []
        if let old = plan.previous {
            let running = NSRunningApplication.runningApplications(withBundleIdentifier: old.identity.app)
                .filter { $0.bundleURL?.standardizedFileURL.path == plan.destination.standardizedFileURL.path }
            for app in running { app.terminate() }
            for _ in 0..<60 where running.contains(where: { !$0.isTerminated }) {
                try await Task.sleep(nanoseconds: 100_000_000)
            }
            guard running.allSatisfy(\.isTerminated) else {
                throw SetupError("Quit Desktop Widgets, then open this installer again.")
            }
            if old.identity.group != expected.group {
                do { arguments = try AppearanceTransfer.launchArguments(plan.appearance(home: home)) }
                catch {
                    guard alert("Appearance settings weren’t available",
                                "Setup can keep the old data and continue with the new app’s settings. You can choose a theme in Appearance after installing.",
                                button: "Continue", cancel: true) else { return }
                }
            }
        }
        try refresh.withLocks {
            guard try discover() == plan else { throw SetupError("The installed copy changed. Open setup again.") }
            _ = try plan.backup(home: home)
            try refresh.withDisabledSchedule {
                try plan.replace(staged: staged, verify: verify)
            }
        }
        // The swapped-out bundle is also archived. Remove it before Launch
        // Services sees two copies of the same widget extension.
        if updating { try? files.removeItem(at: staged) }
        let configuration = NSWorkspace.OpenConfiguration()
        configuration.arguments = arguments
        configuration.createsNewApplicationInstance = true
        do {
            _ = try await NSWorkspace.shared.openApplication(at: plan.destination, configuration: configuration)
        } catch {
            NSWorkspace.shared.activateFileViewerSelecting([plan.destination])
            alert("Desktop Widgets is installed", "Automatic refresh is off. Open the selected app in Finder. If your theme didn’t carry over, choose it in Appearance.", button: "Done")
        }
    }
}
