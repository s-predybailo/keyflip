import AppKit
import ApplicationServices
import Carbon.HIToolbox
import os

/// Replaces selected text in the frontmost app using AX API, clipboard read, or Unicode typing.
final class TextReplacer {
    static let shared = TextReplacer()

    /// Marker for synthetic events so HotkeyMonitor ignores them.
    static let syntheticEventUserData: Int64 = 0x4B46_4C50 // "KFLP"

    private let logger = Logger(subsystem: "dev.keyflip.app", category: "text")

    private init() {}

    func convertSelection() {
        guard PermissionsManager.hasAccessibility else {
            logger.error("Accessibility permission missing")
            return
        }

        DispatchQueue.global(qos: .userInitiated).async { [self] in
            guard let selected = fetchSelectedText(), !selected.isEmpty else {
                logger.warning("No selected text found")
                return
            }

            let converted = LayoutConverter.convert(selected)
            guard converted != selected else {
                logger.info("Text unchanged after conversion")
                return
            }

            logger.info("Converting \"\(selected, privacy: .public)\" -> \"\(converted, privacy: .public)\"")

            if setSelectedTextViaAX(converted) {
                logger.info("Replaced via Accessibility API")
                return
            }

            typeUnicodeReplacingSelection(converted)
        }
    }

    // MARK: - Read selection

    private func fetchSelectedText() -> String? {
        if let text = getSelectedTextViaAX(), !text.isEmpty {
            return text
        }
        return getSelectedTextViaClipboard()
    }

    private func getSelectedTextViaAX() -> String? {
        guard let element = focusedElement() else { return nil }
        var value: CFTypeRef?
        let error = AXUIElementCopyAttributeValue(element, kAXSelectedTextAttribute as CFString, &value)
        guard error == .success, let text = value as? String, !text.isEmpty else {
            return nil
        }
        return text
    }

    private func getSelectedTextViaClipboard() -> String? {
        let pasteboard = NSPasteboard.general
        let saved = pasteboard.string(forType: .string)

        simulateCopy()
        Thread.sleep(forTimeInterval: 0.1)

        let selected = pasteboard.string(forType: .string)
        restoreClipboard(saved)

        guard let selected, !selected.isEmpty else { return nil }
        return selected
    }

    // MARK: - Write selection

    @discardableResult
    private func setSelectedTextViaAX(_ text: String) -> Bool {
        guard let element = focusedElement() else { return false }
        let error = AXUIElementSetAttributeValue(element, kAXSelectedTextAttribute as CFString, text as CFTypeRef)
        return error == .success
    }

    private func typeUnicodeReplacingSelection(_ text: String) {
        // Typing Unicode replaces the current selection in most applications.
        Thread.sleep(forTimeInterval: 0.03)
        typeUnicode(text)
        logger.info("Replaced via Unicode typing")
    }

    private func focusedElement() -> AXUIElement? {
        let systemWide = AXUIElementCreateSystemWide()
        var element: CFTypeRef?
        let error = AXUIElementCopyAttributeValue(systemWide, kAXFocusedUIElementAttribute as CFString, &element)
        guard error == .success, let ref = element else { return nil }
        return (ref as! AXUIElement)
    }

    // MARK: - Clipboard helpers

    private func restoreClipboard(_ saved: String?) {
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        if let saved {
            pasteboard.setString(saved, forType: .string)
        }
    }

    // MARK: - Unicode typing

    func typeUnicode(_ text: String) {
        guard let source = CGEventSource(stateID: .combinedSessionState) else { return }

        var buffer = Array(text.utf16)
        guard !buffer.isEmpty else { return }

        guard let keyDown = CGEvent(keyboardEventSource: source, virtualKey: 0, keyDown: true),
              let keyUp = CGEvent(keyboardEventSource: source, virtualKey: 0, keyDown: false) else {
            return
        }

        keyDown.flags = []
        keyUp.flags = []
        keyDown.setIntegerValueField(.eventSourceUserData, value: Self.syntheticEventUserData)
        keyUp.setIntegerValueField(.eventSourceUserData, value: Self.syntheticEventUserData)
        keyDown.keyboardSetUnicodeString(stringLength: buffer.count, unicodeString: &buffer)
        keyUp.keyboardSetUnicodeString(stringLength: buffer.count, unicodeString: &buffer)
        keyDown.post(tap: .cghidEventTap)
        keyUp.post(tap: .cghidEventTap)
    }

    // MARK: - Key simulation

    private func simulateCopy() {
        postKeyCombo(keyCode: CGKeyCode(kVK_ANSI_C), flags: .maskCommand)
    }

    private func postKeyCombo(keyCode: CGKeyCode, flags: CGEventFlags) {
        guard let source = CGEventSource(stateID: .combinedSessionState) else { return }
        guard let keyDown = CGEvent(keyboardEventSource: source, virtualKey: keyCode, keyDown: true),
              let keyUp = CGEvent(keyboardEventSource: source, virtualKey: keyCode, keyDown: false) else {
            return
        }
        keyDown.flags = flags
        keyUp.flags = flags
        keyDown.setIntegerValueField(.eventSourceUserData, value: Self.syntheticEventUserData)
        keyUp.setIntegerValueField(.eventSourceUserData, value: Self.syntheticEventUserData)
        keyDown.post(tap: .cghidEventTap)
        Thread.sleep(forTimeInterval: 0.01)
        keyUp.post(tap: .cghidEventTap)
    }
}
