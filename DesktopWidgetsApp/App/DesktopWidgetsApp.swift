import AppKit
import SwiftUI
import WidgetKit

@main
struct DesktopWidgetsApp: App {
    init() {
        if DesktopWidgetsInstallationStatus.current().isDeveloperIDRelease,
           AppearanceTransfer.importIfNeeded(arguments: CommandLine.arguments, store: .live) {
            WidgetCenter.shared.reloadAllTimelines()
        }
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .onOpenURL { incomingURL in
                    guard let externalURL = DesktopWidgetsURLRouter.externalURL(for: incomingURL) else {
                        return
                    }
                    NSWorkspace.shared.open(externalURL)
                }
        }
        .defaultSize(width: 980, height: 720)
    }
}
