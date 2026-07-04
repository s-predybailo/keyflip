import SwiftUI

@main
struct KeyFlipApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @StateObject private var appState = AppState()

    var body: some Scene {
        MenuBarExtra {
            KeyFlipMenuView()
                .environmentObject(appState)
        } label: {
            MenuBarIcon(isActive: appState.isActive)
        }
        .menuBarExtraStyle(.menu)
    }
}

@MainActor
final class AppState: ObservableObject {
    @Published private(set) var isMonitoring = false

    var isActive: Bool {
        PermissionsManager.canMonitorHotkey && HotkeyMonitor.shared.isRunning
    }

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

    func refreshPermissions() {
        PermissionsManager.logStatus()
        if PermissionsManager.canMonitorHotkey {
            if !HotkeyMonitor.shared.isRunning {
                _ = HotkeyMonitor.shared.start()
            }
            isMonitoring = HotkeyMonitor.shared.isRunning
        } else {
            HotkeyMonitor.shared.stop()
            isMonitoring = false
        }
        objectWillChange.send()
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var permissionTimer: Timer?
    private var lastAllGranted = false

    func applicationDidFinishLaunching(_ notification: Notification) {
        DebugLog.reset()
        DebugLog.write("приложение запущено")
        NSApp.setActivationPolicy(.accessory)

        PermissionsManager.requestAccessibility()
        PermissionsManager.requestInputMonitoring()
        PermissionsManager.logStatus()

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(refreshMonitors),
            name: NSApplication.didBecomeActiveNotification,
            object: nil
        )

        refreshMonitors()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in
            self?.refreshMonitors()
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) { [weak self] in
            self?.refreshMonitors()
            self?.showPermissionAlertIfNeeded()
        }

        permissionTimer = Timer.scheduledTimer(withTimeInterval: 1.5, repeats: true) { [weak self] _ in
            self?.refreshMonitors()
        }
    }

    @objc private func refreshMonitors() {
        let canStart = PermissionsManager.canMonitorHotkey
        if canStart {
            if !HotkeyMonitor.shared.isRunning {
                let started = HotkeyMonitor.shared.start()
                DebugLog.write("refreshMonitors: start=\(started) running=\(HotkeyMonitor.shared.isRunning)")
            }
        } else if HotkeyMonitor.shared.isRunning {
            HotkeyMonitor.shared.stop()
            DebugLog.write("refreshMonitors: остановлен (нет универсального доступа)")
        } else if !PermissionsManager.hasAccessibility {
            PermissionsManager.requestAccessibility()
        }

        if canStart != lastAllGranted {
            lastAllGranted = canStart
            NotificationCenter.default.post(name: .keyFlipPermissionsChanged, object: nil)
        }
    }

    func applicationWillTerminate(_ notification: Notification) {
        permissionTimer?.invalidate()
        HotkeyMonitor.shared.stop()
    }

    private func showPermissionAlertIfNeeded() {
        guard !PermissionsManager.canMonitorHotkey else { return }

        let alert = NSAlert()
        alert.messageText = S.alertTitle
        alert.informativeText = S.alertBody(path: Bundle.main.bundlePath)
        alert.addButton(withTitle: S.alertReveal)
        alert.addButton(withTitle: S.alertOpenSettings)
        alert.addButton(withTitle: S.alertLater)
        let response = alert.runModal()
        if response == .alertFirstButtonReturn {
            PermissionsManager.revealAppInFinder()
        } else if response == .alertSecondButtonReturn {
            PermissionsManager.openAccessibilitySettings()
        }
    }
}

struct KeyFlipMenuView: View {
    @EnvironmentObject private var appState: AppState

    var body: some View {
        Group {
            if PermissionsManager.canMonitorHotkey {
                if HotkeyMonitor.shared.isRunning {
                    Text(S.active)
                    Text(S.activeHint)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    if !PermissionsManager.hasInputMonitoring {
                        Text(S.fallbackMode)
                            .font(.caption2)
                            .foregroundStyle(.orange)
                    }
                } else {
                    Text(S.monitoringFailed)
                        .font(.headline)
                    Text(S.monitoringFailedHint)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            } else {
                Text(S.permissionsRequired)
                    .font(.headline)
                if !PermissionsManager.hasAccessibility {
                    Text(S.accessibilityOff)
                        .font(.caption)
                        .foregroundStyle(.orange)
                    Button(S.revealInFinder) {
                        PermissionsManager.revealAppInFinder()
                    }
                    Button(S.openAccessibility) {
                        PermissionsManager.openAccessibilitySettings()
                    }
                    Text(S.dragAppHint)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                    Text(PermissionsManager.bundlePath)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .lineLimit(4)
                }
                if !PermissionsManager.hasInputMonitoring {
                    Text(S.inputMonitoringOptional)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                    Button(S.openInputMonitoring) {
                        PermissionsManager.openInputMonitoringSettings()
                    }
                }
                Text(S.afterGranting)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Divider()

            Button(S.refreshPermissions) {
                appState.refreshPermissions()
            }

            Divider()

            Button(S.convertNow) {
                TextReplacer.shared.convertSelection()
            }

            Divider()

            Button(S.showDebugLog) {
                NSWorkspace.shared.open(URL(fileURLWithPath: DebugLog.logFilePath))
            }

            Divider()

            Button(S.about) {
                showAboutPanel()
            }

            Button(S.quit) {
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
            .applicationName: S.appName,
            .applicationVersion: "0.1.0",
            .credits: NSAttributedString(string: S.aboutCredits),
        ]
        NSApplication.shared.orderFrontStandardAboutPanel(options: options)
    }
}
