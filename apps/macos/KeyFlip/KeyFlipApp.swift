import SwiftUI

@main
struct KeyFlipApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @StateObject private var appState = AppState()

    var body: some Scene {
        MenuBarExtra("KeyFlip", systemImage: appState.statusIcon) {
            KeyFlipMenuView()
                .environmentObject(appState)
        }
        .menuBarExtraStyle(.menu)
    }
}

final class AppState: ObservableObject {
    @Published var isActive = false

    var statusIcon: String {
        if PermissionsManager.hasAccessibility && PermissionsManager.hasInputMonitoring {
            return "character.textbox"
        }
        return "character.textbox.badge.exclamationmark"
    }

    func refreshPermissions() {
        isActive = PermissionsManager.hasAccessibility && PermissionsManager.hasInputMonitoring
        if isActive {
            HotkeyMonitor.shared.start()
        } else {
            HotkeyMonitor.shared.stop()
        }
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)

        if !PermissionsManager.hasAccessibility {
            PermissionsManager.requestAccessibility()
        }
        if !PermissionsManager.hasInputMonitoring {
            PermissionsManager.requestInputMonitoring()
        }

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(applicationBecameActive),
            name: NSApplication.didBecomeActiveNotification,
            object: nil
        )

        startMonitorsIfAllowed()
    }

    @objc private func applicationBecameActive() {
        startMonitorsIfAllowed()
    }

    private func startMonitorsIfAllowed() {
        if PermissionsManager.hasAccessibility && PermissionsManager.hasInputMonitoring {
            HotkeyMonitor.shared.start()
        }
    }
}

struct KeyFlipMenuView: View {
    @EnvironmentObject private var appState: AppState

    var body: some View {
        Group {
            if PermissionsManager.hasAccessibility && PermissionsManager.hasInputMonitoring {
                Text("KeyFlip is active")
                Text("Select text and press Option (⌥)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else {
                Text("Permissions required")
                    .font(.headline)
                if !PermissionsManager.hasAccessibility {
                    Button("Open Accessibility Settings…") {
                        PermissionsManager.openAccessibilitySettings()
                    }
                }
                if !PermissionsManager.hasInputMonitoring {
                    Button("Open Input Monitoring Settings…") {
                        PermissionsManager.openInputMonitoringSettings()
                    }
                }
            }

            Divider()

            Button("Refresh permissions") {
                appState.refreshPermissions()
            }

            Divider()

            Button("About KeyFlip") {
                NSApplication.shared.orderFrontStandardAboutPanel(
                    options: [
                        .applicationName: "KeyFlip",
                        .applicationVersion: "0.1.0",
                        .credits: NSAttributedString(string: "Open-source Punto Switcher alternative"),
                    ]
                )
            }

            Button("Quit KeyFlip") {
                NSApplication.shared.terminate(nil)
            }
            .keyboardShortcut("q")
        }
        .onAppear {
            appState.refreshPermissions()
        }
    }
}
