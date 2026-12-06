// Moves the mouse pointer from the keyboard, for windows such as macOS permission prompts that ignore keys.
// hjkl or arrows move, Shift + those scrolls, hold s to go slowly, Space or Return clicks, Esc quits.
// Running keymouse again quits the copy that is already running.
import AppKit

let otherInstances = NSWorkspace.shared.runningApplications.filter {
    $0.executableURL == Bundle.main.executableURL && $0.processIdentifier != getpid()
}
if !otherInstances.isEmpty {
    otherInstances.forEach { kill($0.processIdentifier, SIGTERM) }
    exit(0)
}

let directionByKeyCode: [Int64: CGVector] = [
    4: CGVector(dx: -1, dy: 0), 123: CGVector(dx: -1, dy: 0),
    37: CGVector(dx: 1, dy: 0), 124: CGVector(dx: 1, dy: 0),
    38: CGVector(dx: 0, dy: 1), 125: CGVector(dx: 0, dy: 1),
    40: CGVector(dx: 0, dy: -1), 126: CGVector(dx: 0, dy: -1),
]
let clickKeyCodes: Set<Int64> = [36, 49, 76]
let escapeKeyCode: Int64 = 53
let slowKeyCode: Int64 = 1
let ringDiameter: CGFloat = 36

var heldMoveKeyCodes = Set<Int64>()
var heldScrollKeyCodes = Set<Int64>()
var movingSince = Date()
var scrollingSince = Date()
var slow = false
var eventTap: CFMachPort?

func combinedDirection(of keyCodes: Set<Int64>) -> CGVector {
    keyCodes.reduce(CGVector.zero) { sum, keyCode in
        CGVector(dx: sum.dx + directionByKeyCode[keyCode]!.dx, dy: sum.dy + directionByKeyCode[keyCode]!.dy)
    }
}

// Swallow plain keys while running so they don't reach the focused app
eventTap = CGEvent.tapCreate(
    tap: .cgSessionEventTap,
    place: .headInsertEventTap,
    options: .defaultTap,
    eventsOfInterest: CGEventMask((1 << CGEventType.keyDown.rawValue) | (1 << CGEventType.keyUp.rawValue)),
    callback: { _, type, event, _ in
        if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
            CGEvent.tapEnable(tap: eventTap!, enable: true)
            return Unmanaged.passUnretained(event)
        }
        let keyCode = event.getIntegerValueField(.keyboardEventKeycode)
        if type == .keyUp {
            heldMoveKeyCodes.remove(keyCode)
            heldScrollKeyCodes.remove(keyCode)
            if keyCode == slowKeyCode { slow = false }
        }
        // Let shortcuts through, including the one that quits keymouse
        if !event.flags.isDisjoint(with: [.maskCommand, .maskAlternate, .maskControl]) {
            return Unmanaged.passUnretained(event)
        }
        if type == .keyUp { return nil }
        if keyCode == escapeKeyCode { exit(0) }
        if event.getIntegerValueField(.keyboardEventAutorepeat) != 0 { return nil }
        if keyCode == slowKeyCode { slow = true }
        if clickKeyCodes.contains(keyCode) {
            // Clicks posted inside this callback don't land
            DispatchQueue.main.async {
                let location = CGEvent(source: nil)!.location
                for mouseType in [CGEventType.leftMouseDown, .leftMouseUp] {
                    CGEvent(mouseEventSource: nil, mouseType: mouseType, mouseCursorPosition: location, mouseButton: .left)!
                        .post(tap: .cghidEventTap)
                    usleep(50_000)
                }
            }
            return nil
        }
        if directionByKeyCode[keyCode] != nil {
            if event.flags.contains(.maskShift) {
                if heldScrollKeyCodes.isEmpty { scrollingSince = Date() }
                heldScrollKeyCodes.insert(keyCode)
            } else {
                if heldMoveKeyCodes.isEmpty { movingSince = Date() }
                heldMoveKeyCodes.insert(keyCode)
            }
        }
        return nil
    },
    userInfo: nil)
guard let eventTap else {
    FileHandle.standardError.write("keymouse: no Accessibility permission for this process\n".data(using: .utf8)!)
    exit(1)
}
CFRunLoopAddSource(CFRunLoopGetMain(), CFMachPortCreateRunLoopSource(nil, eventTap, 0), .commonModes)

// Orange ring that follows the pointer while keymouse is running
let app = NSApplication.shared
app.setActivationPolicy(.accessory)
let ring = NSWindow(
    contentRect: NSRect(x: 0, y: 0, width: ringDiameter, height: ringDiameter),
    styleMask: .borderless, backing: .buffered, defer: false)
ring.backgroundColor = .clear
ring.isOpaque = false
ring.hasShadow = false
ring.ignoresMouseEvents = true
ring.level = .screenSaver
ring.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
ring.contentView!.wantsLayer = true
ring.contentView!.layer!.cornerRadius = ringDiameter / 2
ring.contentView!.layer!.borderWidth = 3
ring.contentView!.layer!.borderColor = NSColor.systemOrange.cgColor
let primaryScreenHeight = NSScreen.screens[0].frame.height

Timer.scheduledTimer(withTimeInterval: 1.0 / 60, repeats: true) { _ in
    var location = CGEvent(source: nil)!.location
    let moveDirection = combinedDirection(of: heldMoveKeyCodes)
    if moveDirection != .zero {
        let speed = slow ? 2 : min(40, 4 + 60 * Date().timeIntervalSince(movingSince))
        var target = CGPoint(x: location.x + moveDirection.dx * speed, y: location.y + moveDirection.dy * speed)
        // Clamp to the current display when the move would leave every display
        var displayID: CGDirectDisplayID = 0
        var displayCount: UInt32 = 0
        CGGetDisplaysWithPoint(target, 1, &displayID, &displayCount)
        if displayCount == 0 {
            CGGetDisplaysWithPoint(location, 1, &displayID, &displayCount)
            let bounds = CGDisplayBounds(displayID)
            target = CGPoint(
                x: min(max(target.x, bounds.minX), bounds.maxX - 1), y: min(max(target.y, bounds.minY), bounds.maxY - 1))
        }
        location = target
        CGEvent(mouseEventSource: nil, mouseType: .mouseMoved, mouseCursorPosition: location, mouseButton: .left)!
            .post(tap: .cghidEventTap)
    }
    let scrollDirection = combinedDirection(of: heldScrollKeyCodes)
    if scrollDirection != .zero {
        let speed = slow ? 2 : min(60, 8 + 80 * Date().timeIntervalSince(scrollingSince))
        // Negative wheel values scroll down and right
        let scroll = CGEvent(
            scrollWheelEvent2Source: nil, units: .pixel, wheelCount: 2,
            wheel1: Int32(-scrollDirection.dy * speed), wheel2: Int32(-scrollDirection.dx * speed), wheel3: 0)!
        // The held Shift would make apps scroll sideways
        scroll.flags = []
        scroll.post(tap: .cghidEventTap)
    }
    MainActor.assumeIsolated {
        ring.setFrameOrigin(NSPoint(x: location.x - ringDiameter / 2, y: primaryScreenHeight - location.y - ringDiameter / 2))
        if !ring.isVisible { ring.orderFrontRegardless() }
    }
}
app.run()
