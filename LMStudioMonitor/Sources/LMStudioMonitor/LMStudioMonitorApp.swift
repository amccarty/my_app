import SwiftUI

@main
struct LMStudioMonitorApp: App {
    @StateObject private var appState = AppState()

    init() {
        // Hide the dock icon — run as a menu bar–only utility.
        // This is equivalent to LSUIElement = YES in Info.plist and works
        // at runtime without requiring a custom Info.plist in the SPM build.
        NSApp.setActivationPolicy(.accessory)
    }

    var body: some Scene {
        // ── Menu bar status item ─────────────────────────────────
        MenuBarExtra {
            MenuBarView()
                .environmentObject(appState)
        } label: {
            MenuBarIconView(appState: appState)
        }
        .menuBarExtraStyle(.menu)

        // ── Settings window (⌘, standard shortcut) ──────────────
        Settings {
            SettingsView()
                .environmentObject(appState)
        }
    }
}
