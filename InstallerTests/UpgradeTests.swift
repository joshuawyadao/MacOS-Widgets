import Foundation

@main
struct UpgradeTests {
    static func main() throws {
        try testLegacyRefresh()
        let files = FileManager.default
        let root = files.temporaryDirectory.appendingPathComponent("setup-\(UUID().uuidString)")
        defer { try? files.removeItem(at: root) }
        let home = root.appendingPathComponent("Home")
        let system = root.appendingPathComponent("Applications")
        let local = home.appendingPathComponent("Applications")
        for folder in [system, local] { try files.createDirectory(at: folder, withIntermediateDirectories: true) }
        let live = AppIdentity(team: "NEW1234567", app: "io.desktopwidgets.personal.new1234567.app",
                               widget: "io.desktopwidgets.personal.new1234567.app.widgets",
                               group: "NEW1234567.io.desktopwidgets.personal.new1234567.shared")
        let original = AppIdentity(team: "OLD1234567", app: "com.joshuawyadao.DesktopWidgets",
                                   widget: "com.joshuawyadao.DesktopWidgets.Widgets",
                                   group: "OLD1234567.com.joshuawyadao.desktop-widgets")
        let release = InstalledProduct(identity: live, build: 22, version: "1.0.0", isRelease: true)
        func discover(_ identity: AppIdentity, build: Int = 21) throws -> Upgrade {
            try Upgrade.discover(home: home, system: system, incoming: release) { _ in
                InstalledProduct(identity: identity, build: build, version: "1.0.0", isRelease: true)
            }
        }
        let clean = try discover(live)
        precondition(clean.previous == nil && clean.destination.deletingLastPathComponent().path == local.path)
        let staged = local.appendingPathComponent("staged.app")
        let marker = "app-version"
        try files.createDirectory(at: staged, withIntermediateDirectories: false)
        try Data([21]).write(to: staged.appendingPathComponent(marker))
        try clean.replace(staged: staged) { _ in }
        let same = try discover(live)
        precondition(!same.identityChanged && same.previous?.build == 21)
        let mismatch = try discover(original)
        precondition(mismatch.identityChanged)
        let backup = try mismatch.backup(home: home)!
        try Upgrade.ditto(["-x", "-k", backup.path, root.path])
        let saved = try Data(contentsOf: root.appendingPathComponent("Desktop Widgets.app/\(marker)"))
        precondition(saved == Data([21]))
        try files.createDirectory(at: staged, withIntermediateDirectories: false)
        try Data([22]).write(to: staged.appendingPathComponent(marker))
        do {
            try mismatch.replace(staged: staged) { _ in throw SetupError("invalid") }
            preconditionFailure("Failed validation did not stop setup")
        } catch let error as SetupError { precondition(error.errorDescription == "invalid") }
        let restored = try Data(contentsOf: mismatch.destination.appendingPathComponent(marker))
        precondition(restored == saved)
        try mismatch.replace(staged: staged) { _ in }
        let updated = try Data(contentsOf: mismatch.destination.appendingPathComponent(marker))
        precondition(updated == Data([22]))
        let unrelated = AppIdentity(team: original.team, app: "unrelated", widget: original.widget, group: original.group)
        do { _ = try discover(unrelated); preconditionFailure("Accepted unrelated app") } catch is SetupError {}
        do { _ = try discover(live, build: 23); preconditionFailure("Accepted downgrade") } catch is SetupError {}
        let other = system.appendingPathComponent("Desktop Widgets.app")
        try files.createDirectory(at: other, withIntermediateDirectories: false)
        do { _ = try discover(live); preconditionFailure("Accepted duplicate apps") } catch is SetupError {}
        try files.removeItem(at: same.destination)
        let systemUpgrade = try discover(live)
        precondition(systemUpgrade.destination.path == other.path)
        try files.createSymbolicLink(at: same.destination, withDestinationURL: other)
        do { _ = try discover(live); preconditionFailure("Accepted symlink") } catch is SetupError {}

        let plist = home.appendingPathComponent("Library/Group Containers/\(original.group)/Library/Preferences/\(original.group).plist")
        try files.createDirectory(at: plist.deletingLastPathComponent(), withIntermediateDirectories: true)
        let values = ["widgetTypography.globalTheme": "modern", "widgetTypography.coverage": "allText",
                      "widgetTypography.override.timeAndDate": "widgetFonts", "widgetTypography.override.weather": "widgetFonts",
                      "widgetTypography.override.calendar": "unknown", "somethingElse": "private"]
        try PropertyListSerialization.data(fromPropertyList: values, format: .binary, options: 0).write(to: plist)
        let choices = try mismatch.appearance(home: home)
        precondition(choices.count == 3 && choices["somethingElse"] == nil)
        let suite = "setup-test-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defer { defaults.removePersistentDomain(forName: suite) }
        let store = WidgetTypographyStore(defaults: defaults)
        store.globalTheme = .editorial
        let args = try AppearanceTransfer.launchArguments(choices)
        precondition(AppearanceTransfer.importIfNeeded(arguments: args, store: store))
        precondition(store.globalTheme == .editorial && store.coverage == .allText && store.override(for: .timeAndDate) == .widgetFonts)
        precondition(!AppearanceTransfer.importIfNeeded(arguments: args, store: store))
        precondition(!AppearanceTransfer.importIfNeeded(arguments: [AppearanceTransfer.argument, "bad"], store: store))
        precondition(defaults.object(forKey: "somethingElse") == nil)
        print("Setup destination, backup, rollback and appearance migration tests passed")
    }
}
