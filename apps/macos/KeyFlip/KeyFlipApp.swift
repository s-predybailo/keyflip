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

@MainActor
final class AppState: ObservableObject {
    @Published private(set) var isMonitoring = false

    init() {
        NotificationCenter.default.addObserver(
            forName: .keyFlipPermissionsChanged,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                self?.refreshPermissions()
            }
        }
    }

    var statusIcon: String {
        if PermissionsManager.allGranted && isMonitoring {
            return "character.textbox"
        }
        return "character.textbox.badge.exclamationmark"
    }

    func refreshPermissions() {
        PermissionsManager.logStatus()
        if PermissionsManager.allGranted {
            if HotkeyMonitor.shared.isRunning {
                isMonitoring = true
            } else {
                isMonitoring = HotkeyMonitor.shared.start()
            }
        } else {
            HotkeyMonitor.shared.stop()
            isMonitoring = false
        }
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var permissionTimer: Timer?
    private var lastAllGranted = false

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)

        PermissionsManager.requestAccessibility()
        PermissionsManager.requestInputMonitoring()

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(refreshMonitors),
            name: NSApplication.didBecomeActiveNotification,
            object: nil
        )

        refreshMonitors()

        permissionTimer = Timer.scheduledTimer(withTimeInterval: 1.5, repeats: true) { [weak self] _ in
            self?.refreshMonitors()
        }
    }

    @objc private func refreshMonitors() {
        let granted = PermissionsManager.allGranted
        let needsRestart = granted && !HotkeyMonitor.shared.isRunning
        if granted != lastAllGranted || needsRestart {
            lastAllGranted = granted
            NotificationCenter.default.post(name: .keyFlipPermissionsChanged, object: nil)
        }
    }

    func applicationWillTerminate(_ notification: Notification) {
        permissionTimer?.invalidate()
        HotkeyMonitor.shared.stop()
    }
}

struct KeyFlipMenuView: View {
    @EnvironmentObject private var appState: AppState

    var body: some View {
        Group {
            if PermissionsManager.allGranted {
                if appState.isMonitoring {
                    Text("KeyFlip is active")
                    Text("Select text, then tap Option (⌥)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                } else {
                    Text("Monitoring failed to start")
                        .font(.headline)
                    Text("Quit and reopen KeyFlip after granting permissions.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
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
                Text("After granting, wait a moment or click Refresh.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Divider()

            Button("Refresh permissions") {
                appState.refreshPermissions()
            }

            Divider()

            Button("Convert selection now") {
                TextReplacer.shared.convertSelection()
            }

            Divider()

            Button("About KeyFlip") {
                showAboutPanel()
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

    private func showAboutPanel() {
        let options: [NSApplication.AboutPanelOptionKey: Any] = [
            .applicationName: "KeyFlip",
            .applicationVersion: "0.1.0",
            .credits: NSAttributedString(string: "Open-source Punto Switcher alternative"),
        ]
        NSApplication.shared.orderFrontStandardAboutPanel(options: options)
    }
}
