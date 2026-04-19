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
    let detoxTracker = DetoxTracker()   // v2 — 21-day protocol
    let userProtocolStore = UserProtocolStore()   // v2 — custom user protocols

    // v2 — always-on-top floating pill (small, draggable, non-blocking)
    private var floatingPill: FloatingPillWindowController?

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

        // v2 — launch the always-on-top floating pill.
        // Double-click pill = expand notch for setup.
        // Right-click = quick actions (stop session, open setup).
        floatingPill = FloatingPillWindowController(timerState: timerState, detoxTracker: detoxTracker)
        floatingPill?.show(
            onExpand: { [weak self] in
                guard let self else { return }
                Task { @MainActor in
                    if !self.isExpanded {
                        await self.notch?.expand()
                        self.isExpanded = true
                    }
                }
            },
            onStop: { [weak self] in
                self?.timerState.stop()
            }
        )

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

            // Kick off the heavy stuff immediately — camera is async, trackers are light.
            self.cameraManager.start()
            self.appSwitchTracker.startTracking()

            // Snapshot the main-actor values we need before jumping off.
            let venture = self.timerState.selectedVenture
            let trailKey = self.timerState.selectedTrail
            let whyZ = self.timerState.whyZ
            let popoverOpenedAt = self.timerState.popoverOpenedAt
            let detoxActive = self.detoxTracker.isActive
            let userSlugs = self.userProtocolStore.activeSlugs

            // Defer the disk read (BlockReader reads Obsidian vault files — can be slow
            // if iCloud is evicting) + session record build onto a background queue so
            // the START click returns instantly and the UI doesn't beachball.
            Task.detached(priority: .userInitiated) { [weak self] in
                var xCapability: String? = nil
                var kIdentity: String? = nil
                if let key = trailKey, let trail = Trail(rawValue: key) {
                    xCapability = trail.capability
                    kIdentity = trail.identity.rawValue
                }

                var thinkingTax = 0
                if let opened = popoverOpenedAt {
                    thinkingTax = Int(Date().timeIntervalSince(opened))
                }

                var activeProtocols: [String] = []
                if detoxActive {
                    activeProtocols.append("dopamine-detox")
                }
                if let block = BlockReader.loadActiveBlock() {
                    activeProtocols.append(block.name.lowercased().replacingOccurrences(of: " ", with: "-"))
                }
                activeProtocols.append("q2-85-day")
                activeProtocols.append(contentsOf: userSlugs)

                let session = FocusSession(
                    name: name,
                    venture: venture,
                    trail: trailKey,
                    xCapability: xCapability,
                    kIdentity: kIdentity,
                    protocols: activeProtocols,
                    whyZ: whyZ.isEmpty ? nil : whyZ,
                    thinkingTaxSeconds: thinkingTax
                )

                await MainActor.run {
                    self?.currentSession = session
                }
            }

            // v2 — on session start, collapse the notch. Pill stays visible with the timer ticking.
            Task { @MainActor in
                if self.isExpanded {
                    await self.notch?.compact()
                    self.isExpanded = false
                }
            }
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
            self.cameraManager.stop()

            // v2 — re-expand notch after session ends so user can set up the next one.
            Task { @MainActor in
                if !self.isExpanded {
                    await self.notch?.expand()
                    self.isExpanded = true
                }
            }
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
        // Play a warning sound immediately
        soundEngine.playDistracted()

        // Send a system notification with high priority
        let content = UNMutableNotificationContent()
        content.title = "ISHU: Stay Focused!"
        content.body = "You switched to \(toApp). Get back to \"\(currentSession?.name ?? "your task")\"!"
        content.sound = .default
        content.interruptionLevel = .timeSensitive

        // Remove any pending distraction notifications first to avoid queuing
        UNUserNotificationCenter.current().removeDeliveredNotifications(withIdentifiers: ["distraction-alert"])

        let request = UNNotificationRequest(
            identifier: "distraction-alert",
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
        // Request permission at launch but do NOT start capture.
        // Camera starts only when a focus session begins (see setupSessionTracking).
        cameraManager.requestAccess()
    }

    private func setupFocusLoop() {
        focusUpdateTimer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self] _ in
            Task { @MainActor in
                guard let self else { return }

                self.focusMoodController.isTimerActive = self.timerState.isRunning
                self.focusMoodController.update(isFocused: self.focusDetector.isFocused)

                // v2 — if detox active AND not in a session, eyes show the detox phase mood.
                // Camera-driven mood takes priority during active sessions.
                if !self.timerState.isRunning, let detoxDay = self.detoxTracker.currentDay {
                    self.timerState.mood = Mood.forDetoxDay(detoxDay)
                } else {
                    self.timerState.mood = self.focusMoodController.mood
                }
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
            guard let self else { return }
            // Only resume camera if a session is active — no reason to burn CPU on wake otherwise.
            if self.timerState.isRunning {
                self.cameraManager.start()
            }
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
        floatingPill?.hide()
        Task {
            await notch?.hide()
        }
    }
}
