import AppKit
import ApplicationServices
import Carbon.HIToolbox

/// Listens for Option key release and triggers layout conversion on selected text.
final class HotkeyMonitor {
    static let shared = HotkeyMonitor()

    private var eventTap: CFMachPort?
    private var runLoopSource: CFRunLoopSource?
    private var optionDown = false
    private var otherKeyWhileOption = false

    private init() {}

    func start() {
        stop()

        let mask = (1 << CGEventType.flagsChanged.rawValue)
            | (1 << CGEventType.keyDown.rawValue)

        let callback: CGEventTapCallBack = { _, type, event, refcon in
            guard let refcon else { return Unmanaged.passUnretained(event) }
            let monitor = Unmanaged<HotkeyMonitor>.fromOpaque(refcon).takeUnretainedValue()
            return monitor.handle(event: event, type: type)
        }

        guard let tap = CGEvent.tapCreate(
            tap: .cgSessionEventTap,
            place: .headInsertEventTap,
            options: .defaultTap,
            eventsOfInterest: CGEventMask(mask),
            callback: callback,
            userInfo: Unmanaged.passUnretained(self).toOpaque()
        ) else {
            NSLog("KeyFlip: failed to create event tap — grant Input Monitoring permission")
            return
        }

        eventTap = tap
        runLoopSource = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, tap, 0)
        CFRunLoopAddSource(CFRunLoopGetMain(), runLoopSource, .commonModes)
        CGEvent.tapEnable(tap: tap, enable: true)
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
    }

    private func handle(event: CGEvent, type: CGEventType) -> Unmanaged<CGEvent>? {
        if event.getIntegerValueField(.eventSourceUserData) == TextReplacer.syntheticEventUserData {
            return Unmanaged.passUnretained(event)
        }

        switch type {
        case .flagsChanged:
            let flags = event.flags
            let optionPressed = flags.contains(.maskAlternate)

            if optionPressed && !optionDown {
                optionDown = true
                otherKeyWhileOption = false
            } else if !optionPressed && optionDown {
                optionDown = false
                if !otherKeyWhileOption {
                    DispatchQueue.main.async {
                        TextReplacer.shared.convertSelection()
                    }
                }
                otherKeyWhileOption = false
            }

        case .keyDown:
            if optionDown {
                otherKeyWhileOption = true
            }

        default:
            break
        }

        return Unmanaged.passUnretained(event)
    }
}
