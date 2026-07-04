import AppKit
import ApplicationServices
import Carbon.HIToolbox
import CoreGraphics

/// Listens for Option key release and triggers layout conversion on selected text.
final class HotkeyMonitor: @unchecked Sendable {
    static let shared = HotkeyMonitor()

    private(set) var isRunning = false

    private var eventTap: CFMachPort?
    private var runLoopSource: CFRunLoopSource?
    private var optionDown = false
    private var otherKeyWhileOption = false
    private var capturedSelection: String?
    private var pollTimer: Timer?

    private init() {}

    @discardableResult
    func start() -> Bool {
        if isRunning { return true }

        if startEventTap() {
            return true
        }

        DebugLog.write("event tap failed, falling back to modifier polling")
        return startPolling()
    }

    private func startEventTap() -> Bool {
        guard PermissionsManager.hasInputMonitoring else {
            DebugLog.write("Input Monitoring permission missing")
            return false
        }

        let mask = CGEventMask(
            (1 << CGEventType.flagsChanged.rawValue)
                | (1 << CGEventType.keyDown.rawValue)
                | (1 << CGEventType.keyUp.rawValue)
                | (1 << CGEventType.tapDisabledByTimeout.rawValue)
                | (1 << CGEventType.tapDisabledByUserInput.rawValue)
        )

        let callback: CGEventTapCallBack = { _, type, event, refcon in
            guard let refcon else { return Unmanaged.passUnretained(event) }
            let monitor = Unmanaged<HotkeyMonitor>.fromOpaque(refcon).takeUnretainedValue()
            return monitor.handle(event: event, type: type)
        }

        guard let tap = createEventTap(mask: mask, callback: callback) else {
            DebugLog.write("CGEvent.tapCreate failed")
            return false
        }

        eventTap = tap
        runLoopSource = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, tap, 0)
        CFRunLoopAddSource(CFRunLoopGetMain(), runLoopSource, .commonModes)
        CGEvent.tapEnable(tap: tap, enable: true)
        isRunning = true
        DebugLog.write("event tap started")
        return true
    }

    private func startPolling() -> Bool {
        guard pollTimer == nil else {
            isRunning = true
            return true
        }

        pollTimer = Timer.scheduledTimer(withTimeInterval: 0.02, repeats: true) { [weak self] _ in
            self?.pollOptionState()
        }
        isRunning = true
        DebugLog.write("modifier polling started")
        return true
    }

    private func pollOptionState() {
        let flags = CGEventSource.flagsState(.hidSystemState)
        handleOptionTransition(optionPressed: flags.contains(.maskAlternate))
    }

    private func stopPolling() {
        pollTimer?.invalidate()
        pollTimer = nil
    }

    func stop() {
        stopPolling()
        if let tap = eventTap {
            CGEvent.tapEnable(tap: tap, enable: false)
        }
        if let source = runLoopSource {
            CFRunLoopRemoveSource(CFRunLoopGetMain(), source, .commonModes)
        }
        eventTap = nil
        runLoopSource = nil
        isRunning = false
        optionDown = false
        otherKeyWhileOption = false
        capturedSelection = nil
    }

    private func createEventTap(mask: CGEventMask, callback: @escaping CGEventTapCallBack) -> CFMachPort? {
        let locations: [CGEventTapLocation] = [
            .cghidEventTap,
            .cgSessionEventTap,
            .cgAnnotatedSessionEventTap,
        ]
        for location in locations {
            if let tap = CGEvent.tapCreate(
                tap: location,
                place: .headInsertEventTap,
                options: .listenOnly,
                eventsOfInterest: mask,
                callback: callback,
                userInfo: Unmanaged.passUnretained(self).toOpaque()
            ) {
                NSLog("KeyFlip: event tap created")
                return tap
            }
        }
        return nil
    }

    private func handle(event: CGEvent, type: CGEventType) -> Unmanaged<CGEvent>? {
        switch type {
        case .tapDisabledByTimeout, .tapDisabledByUserInput:
            NSLog("KeyFlip: event tap disabled, re-enabling")
            if let tap = eventTap {
                CGEvent.tapEnable(tap: tap, enable: true)
            }
            return Unmanaged.passUnretained(event)
        default:
            break
        }

        if event.getIntegerValueField(.eventSourceUserData) == TextReplacer.syntheticEventUserData {
            return Unmanaged.passUnretained(event)
        }

        switch type {
        case .flagsChanged:
            handleFlagsChanged(event)
        case .keyDown:
            if optionDown, !isModifierKeyCode(event) {
                otherKeyWhileOption = true
                DebugLog.write("other key while Option: keyDown keyCode=\(event.getIntegerValueField(.keyboardEventKeycode))")
            }
        default:
            break
        }

        return Unmanaged.passUnretained(event)
    }

    private func isModifierKeyCode(_ event: CGEvent) -> Bool {
        let keyCode = event.getIntegerValueField(.keyboardEventKeycode)
        if keyCode == 0 { return true }
        let modifiers: [Int64] = [
            Int64(kVK_Option), Int64(kVK_RightOption),
            Int64(kVK_Shift), Int64(kVK_RightShift),
            Int64(kVK_Control), Int64(kVK_RightControl),
            Int64(kVK_Command), Int64(kVK_RightCommand),
            Int64(kVK_CapsLock), Int64(kVK_Function),
        ]
        return modifiers.contains(keyCode)
    }

    private func handleFlagsChanged(_ event: CGEvent) {
        handleOptionTransition(optionPressed: event.flags.contains(.maskAlternate))
    }

    private func handleOptionTransition(optionPressed: Bool) {
        if optionPressed && !optionDown {
            optionDown = true
            otherKeyWhileOption = false
            capturedSelection = TextReplacer.shared.readSelectedText()
            DebugLog.write("Option down, captured=\"\(capturedSelection ?? "")\"")
        } else if !optionPressed && optionDown {
            let shouldConvert = !otherKeyWhileOption
            let selection = capturedSelection
            optionDown = false
            otherKeyWhileOption = false
            capturedSelection = nil
            DebugLog.write("Option up, convert=\(shouldConvert)")
            if shouldConvert {
                TextReplacer.shared.convertSelection(captured: selection)
            }
        }
    }
}
