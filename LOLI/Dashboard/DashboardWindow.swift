import AppKit
import SwiftUI

@MainActor
class DashboardWindowController {
    private var window: NSWindow?

    func show(sessionStore: SessionStore) {
        if let existing = window, existing.isVisible {
            existing.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
            return
        }

        let dashboardView = DashboardView(store: sessionStore)
        let hostingView = NSHostingView(rootView: dashboardView)

        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 700, height: 600),
            styleMask: [.titled, .closable, .resizable, .miniaturizable],
            backing: .buffered,
            defer: false
        )
        window.title = "LOLI - Focus Dashboard"
        window.contentView = hostingView
        window.center()
        window.isReleasedWhenClosed = false
        window.makeKeyAndOrderFront(nil)
        window.minSize = NSSize(width: 500, height: 400)
        NSApp.activate(ignoringOtherApps: true)
        self.window = window
    }
}
