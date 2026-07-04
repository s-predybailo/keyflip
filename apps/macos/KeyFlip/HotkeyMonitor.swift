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

    private init() {}

    @discardableResult
    func start() -> Bool {
        stop()

        guard PermissionsManager.hasInputMonitoring else {
            NSLog("KeyFlip: Input Monitoring permission missing")
            isRunning = false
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
            NSLog("KeyFlip: CGEvent.tapCreate failed — restart app after granting Input Monitoring")
            isRunning = false
            return false
        }

        eventTap = tap
        runLoopSource = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, tap, 0)
        CFRunLoopAddSource(CFRunLoopGetMain(), runLoopSource, .commonModes)
        CGEvent.tapEnable(tap: tap, enable: true)
        isRunning = true
        NSLog("KeyFlip: event tap started")
        return true
    }

    func stop() {
        if let tap = eventTap {
            CGEvent.tapEnable(tap: tap, enable: false)
        }
        if let source = runLoopSource {
            CFRunLoopRemoveSource(CFRunLoopGetMain(), source, .commonModes)
        }
        eventTap = nil
        runLoopSource = nil
        isRunning = false
    }

    private func createEventTap(mask: CGEventMask, callback: @escaping CGEventTapCallBack) -> CFMachPort? {
        let locations: [CGEventTapLocation] = [.cgSessionEventTap, .cgAnnotatedSessionEventTap]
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
        case .keyDown, .keyUp:
            if optionDown {
                otherKeyWhileOption = true
            }
        default:
            break
        }

        return Unmanaged.passUnretained(event)
    }

    private func handleFlagsChanged(_ event: CGEvent) {
        let flags = event.flags
        let optionPressed = flags.contains(.maskAlternate)

        if optionPressed && !optionDown {
            optionDown = true
            otherKeyWhileOption = false
        } else if !optionPressed && optionDown {
            let shouldConvert = !otherKeyWhileOption
            optionDown = false
            otherKeyWhileOption = false
            if shouldConvert {
                DispatchQueue.main.async {
                    TextReplacer.shared.convertSelection()
                }
            }
        }
    }
}
