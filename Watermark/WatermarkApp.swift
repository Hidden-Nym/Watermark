import SwiftUI
import AppKit

@main
struct WatermarkApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @StateObject private var settings = WatermarkSettings.shared

    var body: some Scene {
        MenuBarExtra("Watermark", systemImage: "drop.fill") {
            SettingsView(settings: settings)
        }
        .menuBarExtraStyle(.window)   // drop-down panel, not a plain menu
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var overlay: OverlayController?

    func applicationDidFinishLaunching(_ notification: Notification) {
        // Menu-bar utility: no Dock icon, no main window.
        NSApp.setActivationPolicy(.accessory)
        overlay = OverlayController(settings: .shared)
    }
}
