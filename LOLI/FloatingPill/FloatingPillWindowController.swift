import AppKit
import SwiftUI

/// Hosts the FloatingPillView in a borderless, always-on-top, draggable NSWindow.
/// Positions top-right by default. Movable by window background.
/// Persists user's chosen position in UserDefaults.
@MainActor
class FloatingPillWindowController {
    private var window: NSWindow?
    private let timerState: TimerState
    private let detoxTracker: DetoxTracker
    private let originKey = "loli.pill.origin"

    init(timerState: TimerState, detoxTracker: DetoxTracker) {
        self.timerState = timerState
        self.detoxTracker = detoxTracker
    }

    func show(onExpand: @escaping () -> Void, onStop: @escaping () -> Void) {
        if let existing = window {
            existing.orderFrontRegardless()
            return
        }

        let view = FloatingPillView(
            timerState: timerState,
            detoxTracker: detoxTracker,
            onExpand: onExpand,
            onStop: onStop
        )
        let hosting = NSHostingView(rootView: view)

        // Extra padding so glow + shadow aren't clipped by window bounds.
        let win = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 310, height: 60),
            styleMask: [.borderless, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        win.level = .floating
        win.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle]
        win.isOpaque = false
        win.backgroundColor = .clear
        win.hasShadow = false
        win.contentView = hosting
        win.isMovableByWindowBackground = true
        win.ignoresMouseEvents = false

        // Restore saved origin, or default to top-right
        if let saved = UserDefaults.standard.stringArray(forKey: originKey),
           saved.count == 2,
           let x = Double(saved[0]),
           let y = Double(saved[1]) {
            win.setFrameOrigin(NSPoint(x: x, y: y))
        } else if let screen = NSScreen.main {
            let visible = screen.visibleFrame
            let x = visible.maxX - 190
            let y = visible.maxY - 58
            win.setFrameOrigin(NSPoint(x: x, y: y))
        }

        win.makeKeyAndOrderFront(nil)
        win.orderFrontRegardless()
        self.window = win

        // Save position when window moves
        NotificationCenter.default.addObserver(
            forName: NSWindow.didMoveNotification,
            object: win,
            queue: .main
        ) { [weak self] note in
            guard let self, let movedWin = note.object as? NSWindow else { return }
            let o = movedWin.frame.origin
            UserDefaults.standard.set(
                [String(Double(o.x)), String(Double(o.y))],
                forKey: self.originKey
            )
        }
    }

    func hide() {
        window?.orderOut(nil)
    }
}
