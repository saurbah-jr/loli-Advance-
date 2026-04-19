import AppKit
import SwiftUI

class DashboardWindowController {
    private var window: NSWindow?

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
    }
}
