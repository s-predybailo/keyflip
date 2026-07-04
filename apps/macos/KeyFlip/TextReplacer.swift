import AppKit
import ApplicationServices
import Carbon.HIToolbox
import CoreGraphics

/// Replaces selected text in the frontmost app using AX API, clipboard, or Unicode typing.
final class TextReplacer: @unchecked Sendable {
    static let shared = TextReplacer()

    /// Marker for synthetic events so HotkeyMonitor ignores them.
    static let syntheticEventUserData: Int64 = 0x4B46_4C50 // "KFLP"

    private init() {}

    func readSelectedText() -> String? {
        fetchSelectedText()
    }

    func convertSelection(captured: String? = nil) {
        guard PermissionsManager.hasAccessibility else {
            DebugLog.write("Accessibility permission missing")
            return
        }

        if let captured, !captured.isEmpty {
            performConversion(with: captured)
            return
        }

        performConversion()
    }

    private func performConversion(with selected: String? = nil) {
        let text = selected ?? fetchSelectedText()
        guard let selected = text, !selected.isEmpty else {
            DebugLog.write("no selected text found")
            return
        }

        let converted = LayoutConverter.convert(selected)
        guard converted != selected else {
            DebugLog.write("text unchanged: \"\(selected)\"")
            return
        }

        DebugLog.write("converting \"\(selected)\" -> \"\(converted)\"")

        if replaceSelectedText(converted) {
            DebugLog.write("conversion succeeded")
        } else {
            DebugLog.write("conversion failed")
        }
    }

    // MARK: - Read selection

    private func fetchSelectedText() -> String? {
        if let text = getSelectedTextViaAX() {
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
        let changeCountBefore = pasteboard.changeCount

        simulateCopy()
        usleep(150_000)

        let selected = pasteboard.string(forType: .string)
        let changed = pasteboard.changeCount != changeCountBefore
        restoreClipboard(saved)

        guard let selected, !selected.isEmpty else { return nil }
        if changed || selected != saved {
            return selected
        }
        return nil
    }

    // MARK: - Write selection

    private func replaceSelectedText(_ text: String) -> Bool {
        if setSelectedTextViaAX(text) {
            NSLog("KeyFlip: replaced via Accessibility API")
            return true
        }
        if typeUnicodeReplacingSelection(text) {
            NSLog("KeyFlip: replaced via Unicode typing")
            return true
        }
        if replaceViaPaste(text) {
            NSLog("KeyFlip: replaced via paste")
            return true
        }
        return false
    }

    @discardableResult
    private func setSelectedTextViaAX(_ text: String) -> Bool {
        guard let element = focusedElement() else { return false }
        let error = AXUIElementSetAttributeValue(element, kAXSelectedTextAttribute as CFString, text as CFTypeRef)
        return error == .success
    }

    private func typeUnicodeReplacingSelection(_ text: String) -> Bool {
        usleep(30_000)
        typeUnicode(text)
        return true
    }

    private func replaceViaPaste(_ text: String) -> Bool {
        let pasteboard = NSPasteboard.general
        let saved = pasteboard.string(forType: .string)
        pasteboard.clearContents()
        pasteboard.setString(text, forType: .string)
        usleep(20_000)
        simulatePaste()
        usleep(80_000)
        restoreClipboard(saved)
        return true
    }

    private func focusedElement() -> AXUIElement? {
        let systemWide = AXUIElementCreateSystemWide()
        var element: CFTypeRef?
        let error = AXUIElementCopyAttributeValue(systemWide, kAXFocusedUIElementAttribute as CFString, &element)
        guard error == .success, let ref = element else { return nil }
        return (ref as! AXUIElement)
    }

    private func restoreClipboard(_ saved: String?) {
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        if let saved {
            pasteboard.setString(saved, forType: .string)
        }
    }

    // MARK: - Unicode typing

    private func typeUnicode(_ text: String) {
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
        keyDown.post(tap: .cgSessionEventTap)
        keyUp.post(tap: .cgSessionEventTap)
    }

    // MARK: - Key simulation

    private static let eventPostTap: CGEventTapLocation = .cgSessionEventTap

    private func simulateCopy() {
        postKeyCombo(keyCode: CGKeyCode(kVK_ANSI_C), flags: .maskCommand)
    }

    private func simulatePaste() {
        postKeyCombo(keyCode: CGKeyCode(kVK_ANSI_V), flags: .maskCommand)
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
        keyDown.post(tap: Self.eventPostTap)
        usleep(10_000)
        keyUp.post(tap: Self.eventPostTap)
    }
}
