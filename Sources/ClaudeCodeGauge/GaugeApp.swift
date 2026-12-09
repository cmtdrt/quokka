import AppKit
import Shared
import SwiftUI

@main
struct GaugeApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @StateObject private var store = UsageStore()

    var body: some Scene {
        MenuBarExtra {
            PopupView()
                .environmentObject(store)
        } label: {
            Image(nsImage: GaugeIcon.image(for: store.usage))
        }
        .menuBarExtraStyle(.window)
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    /// A click on a widget opens `claudecodegauge://refresh`.
    func application(_ application: NSApplication, open urls: [URL]) {
        if urls.contains(where: { $0.scheme == WidgetLink.scheme }) {
            NotificationCenter.default.post(name: .widgetRefreshRequested, object: nil)
        }
    }
}
