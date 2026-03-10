import AppKit

@MainActor
class AppSwitchTracker: ObservableObject {
    @Published var currentApp: String = ""
    @Published var focusApp: String = ""

    var onAppSwitch: ((_ from: String, _ to: String) -> Void)?

    private var observer: Any?
    private var isTracking = false

    func startTracking() {
        guard !isTracking else { return }
        isTracking = true

        // Record the current frontmost app as the focus app
        if let frontApp = NSWorkspace.shared.frontmostApplication?.localizedName {
            focusApp = frontApp
            currentApp = frontApp
        }

        observer = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didActivateApplicationNotification,
            object: nil,
            queue: .main
        ) { [weak self] notification in
            Task { @MainActor in
                guard let self, self.isTracking else { return }
                guard let app = notification.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication,
                      let appName = app.localizedName else { return }

                let previousApp = self.currentApp
                self.currentApp = appName

                // Only trigger if switching away from the focus app
                if previousApp == self.focusApp && appName != self.focusApp {
                    self.onAppSwitch?(previousApp, appName)
                }
            }
        }
    }

    func stopTracking() {
        isTracking = false
        if let observer {
            NSWorkspace.shared.notificationCenter.removeObserver(observer)
        }
        observer = nil
    }

    func setFocusApp(_ name: String) {
        focusApp = name
    }

    /// Returns true if the user is currently on their focus app
    var isOnFocusApp: Bool {
        currentApp == focusApp
    }
}
