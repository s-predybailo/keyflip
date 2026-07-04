import AppKit
import ApplicationServices
import CoreGraphics

enum PermissionsManager {
    static var hasAccessibility: Bool {
        AXIsProcessTrusted()
    }

    static var hasInputMonitoring: Bool {
        if #available(macOS 10.15, *) {
            return CGPreflightListenEventAccess()
        }
        return true
    }

    static var allGranted: Bool {
        hasAccessibility && hasInputMonitoring
    }

    static func requestAccessibility() {
        let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary
        AXIsProcessTrustedWithOptions(options)
    }

    static func requestInputMonitoring() {
        if #available(macOS 10.15, *) {
            CGRequestListenEventAccess()
        }
    }

    static func openAccessibilitySettings() {
        openSettings(for: "Privacy_Accessibility")
    }

    static func openInputMonitoringSettings() {
        openSettings(for: "Privacy_ListenEvent")
    }

    private static func openSettings(for pane: String) {
        if #available(macOS 13.0, *) {
            let url = URL(string: "x-apple.systempreferences:com.apple.settings.PrivacySecurity.extension?\(pane)")!
            NSWorkspace.shared.open(url)
        } else {
            let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?\(pane)")!
            NSWorkspace.shared.open(url)
        }
    }

    static func logStatus() {
        NSLog("KeyFlip: accessibility=%d inputMonitoring=%d", hasAccessibility ? 1 : 0, hasInputMonitoring ? 1 : 0)
    }
}

extension Notification.Name {
    static let keyFlipPermissionsChanged = Notification.Name("keyFlipPermissionsChanged")
}
