import Foundation

func testLegacyRefresh() throws {
    let fm = FileManager.default
    let root = fm.temporaryDirectory.appendingPathComponent("desktop-widgets-legacy-\(UUID().uuidString)")
    try fm.createDirectory(at: root, withIntermediateDirectories: true)
    defer { try? fm.removeItem(at: root) }
    let home = root.appendingPathComponent("home")
    let agent = home.appendingPathComponent("Library/LaunchAgents/io.desktopwidgets.automatic-refresh.plist")
    try fm.createDirectory(at: agent.deletingLastPathComponent(), withIntermediateDirectories: true)
    let loaded = root.appendingPathComponent("loaded")
    let refuse = root.appendingPathComponent("refuse-bootout")
    let inspectError = root.appendingPathComponent("inspect-error")
    let fake = root.appendingPathComponent("launchctl")
    let body = """
    #!/bin/bash
    case "$1" in
      print) test ! -e "\(inspectError.path)" || exit 2; test -e "\(loaded.path)" || exit 113 ;;
      bootout) test ! -e "\(refuse.path)" || exit 1; rm -f "\(loaded.path)" ;;
      bootstrap) touch "\(loaded.path)" ;;
    esac
    """
    try body.write(to: fake, atomically: true, encoding: .utf8)
    try fm.setAttributes([.posixPermissions: 0o755], ofItemAtPath: fake.path)
    func makeAgent(_ label: String = "io.desktopwidgets.automatic-refresh") throws {
        let source = home.appendingPathComponent("Library/Application Support/Desktop Widgets/Installer/Scripts/automatic-refresh.sh").path
        let bytes = try PropertyListSerialization.data(fromPropertyList: ["Label": label, "ProgramArguments": ["/bin/bash", source]], format: .xml, options: 0)
        try bytes.write(to: agent)
    }
    var subject = LegacyRefresh(home: home)
    subject.launchctl = fake

    try makeAgent()
    try Data().write(to: loaded)
    let value = try subject.withLocks { try subject.withDisabledSchedule { 42 } }
    precondition(value == 42)
    precondition(!fm.fileExists(atPath: loaded.path) && !fm.fileExists(atPath: agent.path))
    precondition(!fm.fileExists(atPath: home.appendingPathComponent("Library/Application Support/Desktop Widgets/AutomaticRefresh/run.lock").path))
    try subject.withLocks { try subject.withDisabledSchedule { } }

    try Data().write(to: inspectError)
    do {
        try subject.withLocks { try subject.withDisabledSchedule { } }
        preconditionFailure("Unexpectedly treated an inspection error as an absent job")
    } catch LegacyRefresh.Failure.unableToInspect { }
    try fm.removeItem(at: inspectError)

    try makeAgent("different.job")
    do {
        try subject.withLocks { try subject.withDisabledSchedule { } }
        preconditionFailure("Unexpectedly removed an unrelated job")
    } catch LegacyRefresh.Failure.unsafeAgent {
        precondition(fm.fileExists(atPath: agent.path))
    }
    try fm.removeItem(at: agent)

    // A loaded job without a plist must still be retired by its exact label.
    try Data().write(to: loaded)
    try subject.withLocks { try subject.withDisabledSchedule { } }
    precondition(!fm.fileExists(atPath: loaded.path))

    // If launchctl cannot unload it, the setup must stop before touching the app.
    try makeAgent()
    try Data().write(to: loaded)
    try Data().write(to: refuse)
    do {
        try subject.withLocks { try subject.withDisabledSchedule { } }
        preconditionFailure("Unexpectedly proceeded with a loaded job")
    } catch LegacyRefresh.Failure.jobStillLoaded {
        precondition(fm.fileExists(atPath: loaded.path) && fm.fileExists(atPath: agent.path))
    }
    try fm.removeItem(at: refuse)
    try fm.removeItem(at: loaded)
    try fm.removeItem(at: agent)

    let lock = home.appendingPathComponent("Library/Application Support/Desktop Widgets/AutomaticRefresh/run.lock")
    try fm.createDirectory(at: lock, withIntermediateDirectories: true)
    try String(getpid()).write(to: lock.appendingPathComponent("owner.pid"), atomically: true, encoding: .utf8)
    do {
        try subject.withLocks { }
        preconditionFailure("Unexpectedly stole a live lock")
    } catch LegacyRefresh.Failure.busy { }
    try fm.removeItem(at: lock)
    try fm.createSymbolicLink(at: lock, withDestinationURL: root)
    do {
        try subject.withLocks { }
        preconditionFailure("Unexpectedly followed a lock symlink")
    } catch LegacyRefresh.Failure.unableToLock { }
    try fm.removeItem(at: lock)

    try makeAgent()
    try Data().write(to: loaded)
    do {
        try subject.withLocks { try subject.withDisabledSchedule { throw LegacyRefresh.Failure.busy } }
        preconditionFailure("Body failure was swallowed")
    } catch LegacyRefresh.Failure.busy { }
    precondition(!fm.fileExists(atPath: loaded.path) && !fm.fileExists(atPath: agent.path))
    print("Legacy refresh tests passed")
}
