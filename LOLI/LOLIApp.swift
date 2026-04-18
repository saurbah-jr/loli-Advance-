import SwiftUI
import CoreText
import Sparkle

@main
struct LOLIApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

    var body: some Scene {
        Settings {
            EmptyView()
        }
    }
}

class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusItem: NSStatusItem?
    private var notchController: NotchController?
    // v2 — startingUpdater: false so init won't fatal on missing/invalid EdDSA key in dev builds.
    // Call updaterController.startUpdater() manually when the app is signed for release.
    private let updaterController = SPUStandardUpdaterController(startingUpdater: false, updaterDelegate: nil, userDriverDelegate: nil)
    private var dashboardWindow: DashboardWindowController?

    func applicationDidFinishLaunching(_ notification: Notification) {
        // v2 — single-instance guard: terminate any older LOLI processes.
        // Xcode ⌘R doesn't always kill LSUIElement apps — previous runs linger
        // as background processes with their own menu-bar icons + pill windows.
        let currentPID = ProcessInfo.processInfo.processIdentifier
        let bundleID = Bundle.main.bundleIdentifier ?? "com.suraj.LOLI"
        let others = NSRunningApplication.runningApplications(withBundleIdentifier: bundleID)
            .filter { $0.processIdentifier != currentPID }
        for app in others {
            app.terminate()
        }

        // Register bundled fonts (ATSApplicationFontsPath is iOS-only)
        if let fontsURL = Bundle.main.url(forResource: "Fonts", withExtension: nil) {
            if let fontURLs = try? FileManager.default.contentsOfDirectory(
                at: fontsURL, includingPropertiesForKeys: nil
            ) {
                for url in fontURLs where url.pathExtension == "ttf" {
                    CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
                }
            }
        }

        Analytics.setup()
        Analytics.track("appLaunched")

        // Force light appearance so the frosted glass UI looks consistent
        NSApp.appearance = NSAppearance(named: .aqua)

        NSApp.setActivationPolicy(.accessory)

        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        if let button = statusItem?.button {
            button.image = NSImage(systemSymbolName: "eyes", accessibilityDescription: "LOLI")
        }
        let menu = NSMenu()
        let dashboardItem = NSMenuItem(title: "Focus Dashboard", action: #selector(openDashboard), keyEquivalent: "d")
        dashboardItem.target = self
        menu.addItem(dashboardItem)
        menu.addItem(NSMenuItem.separator())
        let checkForUpdates = NSMenuItem(title: "Check for Updates…", action: #selector(SPUStandardUpdaterController.checkForUpdates(_:)), keyEquivalent: "")
        checkForUpdates.target = updaterController
        menu.addItem(checkForUpdates)
        menu.addItem(NSMenuItem.separator())
        menu.addItem(NSMenuItem(title: "Quit LOLI", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))
        statusItem?.menu = menu

        notchController = NotchController()
        notchController?.show()
    }

    @objc private func openDashboard() {
        guard let controller = notchController else { return }
        if dashboardWindow == nil {
            dashboardWindow = DashboardWindowController()
        }
        dashboardWindow?.show(
            sessionStore: controller.sessionStore,
            detoxTracker: controller.detoxTracker,
            userProtocolStore: controller.userProtocolStore
        )
    }

    func applicationWillTerminate(_ notification: Notification) {
        notchController?.cleanup()
    }
}
