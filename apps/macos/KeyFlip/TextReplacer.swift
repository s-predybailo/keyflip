import AppKit
import ApplicationServices
import Carbon.HIToolbox

/// Replaces selected text in the frontmost app using AX API, clipboard, or Unicode typing.
final class TextReplacer {
    static let shared = TextReplacer()

    /// Marker for synthetic events so HotkeyMonitor ignores them.
    static let syntheticEventUserData: Int64 = 0x4B46_4C50 // "KFLP"

    private init() {}

    func convertSelection() {
        guard PermissionsManager.hasAccessibility else { return }

        if let selected = getSelectedTextViaAX(), !selected.isEmpty {
            let converted = LayoutConverter.convert(selected)
            if converted != selected, setSelectedTextViaAX(converted) {
                return
            }
        }

        convertSelectionViaClipboard()
    }

    // MARK: - Accessibility API

    private func getSelectedTextViaAX() -> String? {
        guard let element = focusedElement() else { return nil }
        var value: CFTypeRef?
        let error = AXUIElementCopyAttributeValue(element, kAXSelectedTextAttribute as CFString, &value)
        guard error == .success, let text = value as? String, !text.isEmpty else {
            return nil
        }
        return text
    }

    @discardableResult
    private func setSelectedTextViaAX(_ text: String) -> Bool {
        guard let element = focusedElement() else { return false }
        let error = AXUIElementSetAttributeValue(element, kAXSelectedTextAttribute as CFString, text as CFTypeRef)
        return error == .success
    }

    private func focusedElement() -> AXUIElement? {
        let systemWide = AXUIElementCreateSystemWide()
        var element: CFTypeRef?
        let error = AXUIElementCopyAttributeValue(systemWide, kAXFocusedUIElementAttribute as CFString, &element)
        guard error == .success, let ref = element else { return nil }
        return (ref as! AXUIElement)
    }

    // MARK: - Clipboard fallback

    private func convertSelectionViaClipboard() {
        let pasteboard = NSPasteboard.general
        let saved = pasteboard.string(forType: .string)

        simulateCopy()
        Thread.sleep(forTimeInterval: 0.08)

        guard let selected = pasteboard.string(forType: .string), !selected.isEmpty else {
            restoreClipboard(saved)
            return
        }

        let converted = LayoutConverter.convert(selected)
        guard converted != selected else {
            restoreClipboard(saved)
            return
        }

        pasteboard.clearContents()
        pasteboard.setString(converted, forType: .string)
        Thread.sleep(forTimeInterval: 0.02)
        simulatePaste()
        Thread.sleep(forTimeInterval: 0.08)
        restoreClipboard(saved)
    }

    private func restoreClipboard(_ saved: String?) {
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        if let saved {
            pasteboard.setString(saved, forType: .string)
        }
    }

    // MARK: - Unicode typing (for apps that block paste)

    func typeUnicode(_ text: String) {
        guard let source = CGEventSource(stateID: .hidSystemState) else { return }
        for scalar in text.unicodeScalars {
            var chars = [UniChar(scalar.value)]
            guard let keyDown = CGEvent(keyboardEventSource: source, virtualKey: 0, keyDown: true),
                  let keyUp = CGEvent(keyboardEventSource: source, virtualKey: 0, keyDown: false) else {
                continue
            }
            keyDown.flags = []
            keyUp.flags = []
            keyDown.setIntegerValueField(.eventSourceUserData, value: Self.syntheticEventUserData)
            keyUp.setIntegerValueField(.eventSourceUserData, value: Self.syntheticEventUserData)
            keyDown.keyboardSetUnicodeString(stringLength: 1, unicodeString: &chars)
            keyUp.keyboardSetUnicodeString(stringLength: 1, unicodeString: &chars)
            keyDown.post(tap: .cghidEventTap)
            keyUp.post(tap: .cghidEventTap)
        }
    }

    // MARK: - Key simulation

    private func simulateCopy() {
        postKeyCombo(keyCode: CGKeyCode(kVK_ANSI_C), flags: .maskCommand)
    }

    private func simulatePaste() {
        postKeyCombo(keyCode: CGKeyCode(kVK_ANSI_V), flags: .maskCommand)
    }

    private func postKeyCombo(keyCode: CGKeyCode, flags: CGEventFlags) {
        guard let source = CGEventSource(stateID: .hidSystemState) else { return }
        guard let keyDown = CGEvent(keyboardEventSource: source, virtualKey: keyCode, keyDown: true),
              let keyUp = CGEvent(keyboardEventSource: source, virtualKey: keyCode, keyDown: false) else {
            return
        }
        keyDown.flags = flags
        keyUp.flags = flags
        keyDown.setIntegerValueField(.eventSourceUserData, value: Self.syntheticEventUserData)
        keyUp.setIntegerValueField(.eventSourceUserData, value: Self.syntheticEventUserData)
        keyDown.post(tap: .cghidEventTap)
        keyUp.post(tap: .cghidEventTap)
    }
}
