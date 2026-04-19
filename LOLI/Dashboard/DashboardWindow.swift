import AppKit
import SwiftUI

class DashboardWindowController {
    private var window: NSWindow?
    private var closeObserver: NSObjectProtocol?

    deinit {
        if let obs = closeObserver {
            NotificationCenter.default.removeObserver(obs)
        }
    }

    func show(sessionStore: SessionStore, detoxTracker: DetoxTracker, userProtocolStore: UserProtocolStore) {
        if let existing = window, existing.isVisible {
            existing.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
            return
        }

        let dashboardView = DashboardView(
            store: sessionStore,
            detoxTracker: detoxTracker,
            userProtocolStore: userProtocolStore
        )
        let hostingView = NSHostingView(rootView: dashboardView)

        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 900, height: 720),
            styleMask: [.titled, .closable, .resizable, .miniaturizable, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        window.title = "ISHU"
        window.titlebarAppearsTransparent = true
        window.titleVisibility = .hidden
        // Keep native traffic lights visible — they give the user real close/min/zoom.
        // Our terminal chrome title sits centered between them.
        window.isMovableByWindowBackground = true
        window.collectionBehavior = [.fullScreenPrimary]
        window.contentView = hostingView
        window.center()
        window.isReleasedWhenClosed = false
        window.makeKeyAndOrderFront(nil)
        window.minSize = NSSize(width: 820, height: 560)
        window.appearance = NSAppearance(named: .aqua)
        NSApp.activate(ignoringOtherApps: true)
        self.window = window

        // Release the window (and its NSHostingView + DashboardView tree) when the
        // user closes it. Without this, the window stays in memory forever for a
        // menu-bar app that may run for weeks.
        if let existing = closeObserver {
            NotificationCenter.default.removeObserver(existing)
        }
        closeObserver = NotificationCenter.default.addObserver(
            forName: NSWindow.willCloseNotification,
            object: window,
            queue: .main
        ) { [weak self] _ in
            self?.window = nil
        }
    }
}
