import SwiftUI
import Combine
import DynamicNotchKit
import UserNotifications

@MainActor
class NotchController: ObservableObject {
    private var notch: DynamicNotch<LOLIExpandedView, LOLICompactLeadingView, LOLICompactTrailingView>?
    @Published var isExpanded = true
    @Published var showOnboarding = !UserDefaults.standard.bool(forKey: "hasCompletedOnboarding")

    let timerState = TimerState()
    let cameraManager = CameraManager()
    let focusDetector = FocusDetector()
    let focusMoodController = FocusMoodController()
    let soundEngine = SoundEngine()
    let lofiPlayer = LofiPlayer()
    let sessionStore = SessionStore()
    let appSwitchTracker = AppSwitchTracker()

    private var currentSession: FocusSession?
    private var focusUpdateTimer: Timer?
    private var cameraRecheckTimer: Timer?
    private var sleepObserver: Any?
    private var wakeObserver: Any?
    private var activateObserver: Any?
    private var cancellables = Set<AnyCancellable>()
    private var lastPhase: DistractionPhase = .none

    func show() {
        notch = DynamicNotch(
            hoverBehavior: [.keepVisible],
            style: .auto
        ) {
            LOLIExpandedView(timerState: self.timerState, soundEngine: self.soundEngine, notchController: self, lofiPlayer: self.lofiPlayer, onToggle: { self.toggleMode() })
        } compactLeading: {
            LOLICompactLeadingView(timerState: self.timerState, onToggle: { self.toggleMode() })
        } compactTrailing: {
            LOLICompactTrailingView(timerState: self.timerState, onToggle: { self.toggleMode() })
        }

        Task {
            await notch?.expand()
        }

        setupCamera()
        setupFocusLoop()
        setupCameraRecheck()
        setupSleepWake()
        setupSessionTracking()
        setupAppSwitchTracking()
        NotificationManager.requestPermission()
        soundEngine.setup()

        // Wire distraction timer reset
        focusMoodController.onTimerReset = { [weak self] in
            guard let self else { return }
            self.soundEngine.playTimerReset()
            self.timerState.resetTimer()
            self.currentSession?.timerResetCount += 1
        }

        // Wire user returned after distraction — auto-restart + chime + happy
        focusMoodController.onUserReturned = { [weak self] in
            guard let self else { return }
            self.timerState.frozen = false
            self.timerState.distractionPhase = .none
            self.soundEngine.playFocusGained()
        }

        // Wire timer completion
        timerState.onComplete = { [weak self] in
            self?.soundEngine.playCelebration()
            self?.soundEngine.playTimerEnd()
            let minutes = (self?.timerState.totalSeconds ?? 0) / 60
            NotificationManager.sendTimerComplete(minutes: minutes)
        }

        // Wire camera authorization
        cameraManager.$isAuthorized
            .receive(on: RunLoop.main)
            .sink { [weak self] authorized in
                self?.timerState.cameraAuthorized = authorized
            }
            .store(in: &cancellables)
    }

    func toggleMode() {
        Task {
            if isExpanded {
                await notch?.compact()
            } else {
                await notch?.expand()
            }
            isExpanded.toggle()
        }
    }

    // MARK: - Session Tracking

    private func setupSessionTracking() {
        timerState.onSessionStart = { [weak self] name in
            guard let self else { return }
            self.currentSession = FocusSession(name: name)
            self.appSwitchTracker.startTracking()
        }

        timerState.onSessionEnd = { [weak self] completed, focusedSecs, totalSecs in
            guard let self, var session = self.currentSession else { return }
            session.endTime = Date()
            session.completed = completed
            session.focusedSeconds = focusedSecs
            session.totalDurationSeconds = totalSecs
            self.sessionStore.save(session)
            self.currentSession = nil
            self.appSwitchTracker.stopTracking()
        }
    }

    // MARK: - App Switch Tracking

    private func setupAppSwitchTracking() {
        appSwitchTracker.onAppSwitch = { [weak self] from, to in
            guard let self, self.timerState.isRunning else { return }

            // Record the distraction
            let record = DistractionRecord(fromApp: from, toApp: to, type: .appSwitch)
            self.currentSession?.distractions.append(record)
            self.currentSession?.distractionCount += 1

            // Send alert notification
            self.sendDistractionAlert(toApp: to)
        }
    }

    private func sendDistractionAlert(toApp: String) {
        // Play a warning sound
        soundEngine.playTimerReset()

        // Send a system notification
        let content = UNMutableNotificationContent()
        content.title = "LOLI: Stay Focused!"
        content.body = "You switched to \(toApp). Get back to \"\(currentSession?.name ?? "your task")\"!"
        content.sound = .default

        let request = UNNotificationRequest(
            identifier: "distraction-\(UUID().uuidString)",
            content: content,
            trigger: nil
        )
        UNUserNotificationCenter.current().add(request)
    }

    // MARK: - Camera

    private func setupCamera() {
        cameraManager.onFrame = { [weak self] buffer in
            self?.focusDetector.processFrame(buffer)
        }
        cameraManager.requestAccess()
    }

    private func setupFocusLoop() {
        focusUpdateTimer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self] _ in
            Task { @MainActor in
                guard let self else { return }

                self.focusMoodController.isTimerActive = self.timerState.isRunning
                self.focusMoodController.update(isFocused: self.focusDetector.isFocused)

                // Update mood for pet preview even when idle
                self.timerState.mood = self.focusMoodController.mood
                self.timerState.isFocused = self.focusDetector.isFocused

                guard self.timerState.isRunning else { return }

                let newPhase = self.focusMoodController.phase

                // Track look-away distractions
                if newPhase == .angry && self.lastPhase != .angry {
                    let record = DistractionRecord(fromApp: "", toApp: "", type: .lookAway)
                    self.currentSession?.distractions.append(record)
                    self.currentSession?.distractionCount += 1
                }

                // Freeze timer when distracted (any phase beyond none)
                self.timerState.frozen = newPhase != .none

                // Update distraction phase for UI
                self.timerState.distractionPhase = newPhase

                self.lastPhase = newPhase
            }
        }
    }

    private func setupCameraRecheck() {
        // Re-check camera permission every 2s (catches Settings toggle without restart)
        cameraRecheckTimer = Timer.scheduledTimer(withTimeInterval: 2.0, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.cameraManager.recheckAuthorization()
            }
        }

        // Also recheck when app becomes active (user returning from Settings)
        activateObserver = NotificationCenter.default.addObserver(
            forName: NSApplication.didBecomeActiveNotification, object: nil, queue: .main
        ) { [weak self] _ in
            self?.cameraManager.recheckAuthorization()
        }
    }

    private func setupSleepWake() {
        sleepObserver = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.screensDidSleepNotification, object: nil, queue: .main
        ) { [weak self] _ in
            self?.cameraManager.stop()
        }
        wakeObserver = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.screensDidWakeNotification, object: nil, queue: .main
        ) { [weak self] _ in
            self?.cameraManager.requestAccess()
        }
    }

    func cleanup() {
        cameraManager.stop()
        appSwitchTracker.stopTracking()
        focusUpdateTimer?.invalidate()
        cameraRecheckTimer?.invalidate()
        if let activateObserver { NotificationCenter.default.removeObserver(activateObserver) }
        if let sleepObserver { NSWorkspace.shared.notificationCenter.removeObserver(sleepObserver) }
        if let wakeObserver { NSWorkspace.shared.notificationCenter.removeObserver(wakeObserver) }
        Task {
            await notch?.hide()
        }
    }
}
