import SwiftUI

/// Expanded notch view — the full HUD that drops from the pill.
/// Brutalist cream body, 4px ink border, block shadow, IshuMascot at top.
/// State-dependent body: onboarding → timer popover (setup) → active timer.
struct LOLIExpandedView: View {
    @ObservedObject var timerState: TimerState
    @ObservedObject var soundEngine: SoundEngine
    @ObservedObject var notchController: NotchController
    @ObservedObject var lofiPlayer: LofiPlayer
    var onToggle: () -> Void
    @State private var isHovering = false

    private var mascotMood: IshuMood {
        if timerState.distractionPhase == .critical { return .critical }
        if timerState.distractionPhase == .angry { return .angry }
        if timerState.isRunning { return .lookingDown }
        return .neutral
    }

    var body: some View {
        ZStack(alignment: .topTrailing) {
            VStack(spacing: Theme.s3) {
                if notchController.showOnboarding {
                    OnboardingView {
                        notchController.showOnboarding = false
                    }
                } else if timerState.showPopover {
                    TimerPopoverView(
                        timerState: timerState,
                        soundEngine: soundEngine,
                        lofiPlayer: lofiPlayer,
                        sessionStore: notchController.sessionStore
                    )
                } else {
                    // Mascot — bigger in active session view
                    IshuMascot(eyeSize: 28, mood: mascotMood, framed: false)
                        .padding(.top, Theme.s2)

                    if timerState.isRunning {
                        activeSessionBody
                    }

                    if !timerState.cameraAuthorized {
                        cameraPermissionView
                    }
                }
            }
            .padding(.horizontal, Theme.s5)
            .padding(.vertical, Theme.s4)
            .background(Theme.bg)
            .overlay(
                Rectangle().stroke(Theme.ink, lineWidth: Theme.borderHeavy)
            )

            if timerState.isRunning {
                closeButton
                    .padding(Theme.s2)
                    .opacity(isHovering ? 1 : 0)
                    .animation(.easeInOut(duration: 0.15), value: isHovering)
            }
        }
        .onHover { hovering in
            isHovering = hovering
        }
    }

    // MARK: - Active session body (big timer + session name)

    @ViewBuilder
    private var activeSessionBody: some View {
        // Session name label (engraved badge style)
        if !timerState.sessionName.isEmpty && timerState.distractionPhase == .none {
            EngravedBadge(
                label: "FOCUSING ON: \(timerState.sessionName)",
                fill: Theme.mint,
                fontSize: 11
            )
        }

        // Big timer display
        timerDisplay

        // Lofi + credit strip
        if timerState.distractionPhase == .none {
            lofiStrip
        } else if timerState.distractionPhase == .critical {
            lookBackWarning
        }
    }

    @ViewBuilder
    private var timerDisplay: some View {
        let isCritical = timerState.distractionPhase == .critical
        Text(timerState.displayText)
            .font(Theme.vt323(52))
            .tracking(2)
            .foregroundColor(isCritical ? Theme.red : Theme.ink)
            .shadow(
                color: isCritical ? Theme.red.opacity(0.5) : .clear,
                radius: isCritical ? 8 : 0
            )
            .shakeWhen(isCritical)
            .onTapGesture { onToggle() }
    }

    private var lookBackWarning: some View {
        Text("— LOOK BACK —")
            .font(Theme.vt323(14))
            .tracking(3)
            .foregroundColor(Theme.red)
            .padding(.vertical, Theme.s2)
            .frame(maxWidth: .infinity)
            .background(Theme.pink.opacity(0.4))
            .overlay(Rectangle().stroke(Theme.red, lineWidth: 2))
    }

    // MARK: - Lofi + credit strip

    private var lofiStrip: some View {
        HStack(spacing: Theme.s2) {
            Button {
                lofiPlayer.toggle()
            } label: {
                HStack(spacing: 3) {
                    Text(lofiPlayer.isPlaying ? "🎧" : "🎧")
                        .font(.system(size: 10))
                    Text(lofiPlayer.isPlaying ? "STOP" : "LOFI")
                        .font(Theme.vt323(11))
                        .tracking(1.5)
                        .foregroundColor(Theme.ink)
                }
                .padding(.horizontal, 6)
                .padding(.vertical, 3)
                .background(lofiPlayer.isPlaying ? Theme.mint : Theme.surfaceContainer)
                .overlay(Rectangle().stroke(Theme.ink, lineWidth: 2))
            }
            .buttonStyle(.plain)

            if lofiPlayer.isPlaying {
                Button {
                    lofiPlayer.nextStation()
                } label: {
                    Text("⏭")
                        .font(.system(size: 10))
                        .padding(.horizontal, 5)
                        .padding(.vertical, 3)
                        .background(Theme.surfaceContainer)
                        .overlay(Rectangle().stroke(Theme.ink, lineWidth: 2))
                }
                .buttonStyle(.plain)

                Text(lofiPlayer.currentStation?.name ?? "")
                    .font(Theme.vt323(10))
                    .foregroundColor(Theme.inkMuted)
                    .lineLimit(1)
            }

            Spacer()

            HStack(spacing: 3) {
                Text("made with")
                    .font(Theme.vt323(10))
                    .foregroundColor(Theme.inkMuted)
                Text("♥")
                    .font(.system(size: 9))
                    .foregroundColor(Theme.red)
                Text("litt")
                    .font(Theme.vt323(10))
                    .foregroundColor(Theme.inkMuted)
            }
        }
    }

    // MARK: - Camera permission

    private var cameraPermissionView: some View {
        VStack(spacing: Theme.s2) {
            Text("⚠ CAMERA NEEDED")
                .font(Theme.vt323(14))
                .tracking(2)
                .foregroundColor(Theme.red)

            Text("ISHU watches your face to detect look-aways. Nothing recorded.")
                .font(Theme.vt323(12))
                .foregroundColor(Theme.inkMuted)
                .multilineTextAlignment(.center)
                .padding(.horizontal, Theme.s4)

            Button("OPEN SETTINGS") {
                if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Camera") {
                    NSWorkspace.shared.open(url)
                }
            }
            .buttonStyle(.plain)
            .font(Theme.vt323(12))
            .tracking(2)
            .foregroundColor(Theme.ink)
            .padding(.horizontal, Theme.s4)
            .padding(.vertical, Theme.s2)
            .background(Theme.yellow)
            .overlay(Rectangle().stroke(Theme.ink, lineWidth: Theme.borderHeavy))
            .shadow(color: Theme.ink, radius: 0, x: -3, y: 3)
        }
        .padding(.top, Theme.s2)
    }

    // MARK: - Close button

    private var closeButton: some View {
        Button {
            lofiPlayer.stop()
            timerState.stop()
        } label: {
            Text("×")
                .font(Theme.vt323(14))
                .foregroundColor(Theme.ink)
                .frame(width: 20, height: 20)
                .background(Theme.surfaceContainer)
                .overlay(Rectangle().stroke(Theme.ink, lineWidth: 2))
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Compact views (when notch is collapsed)

struct LOLICompactLeadingView: View {
    @ObservedObject var timerState: TimerState
    var onToggle: () -> Void

    private var mascotMood: IshuMood {
        if timerState.distractionPhase == .critical { return .critical }
        if timerState.distractionPhase == .angry { return .angry }
        if timerState.isRunning { return .lookingDown }
        return .neutral
    }

    var body: some View {
        IshuMascot(eyeSize: 10, mood: mascotMood, framed: false)
            .frame(width: 40, height: 20)
            .onTapGesture { onToggle() }
    }
}

struct LOLICompactTrailingView: View {
    @ObservedObject var timerState: TimerState
    var onToggle: () -> Void

    var body: some View {
        if timerState.isRunning {
            Text(timerState.displayText)
                .font(Theme.vt323(18))
                .foregroundColor(Theme.ink)
                .onTapGesture { onToggle() }
        }
    }
}

// MARK: - Shake effect for timer (re-used from IshuMascot)
// Legacy name kept from prior code; used by timerDisplay above.
struct ShakeEffect: ViewModifier {
    var shaking: Bool
    @State private var offset: CGFloat = 0
    @State private var shakeTimer: Timer?

    func body(content: Content) -> some View {
        content
            .offset(x: offset)
            .onChange(of: shaking) { _, on in
                if on { startShake() } else { stopShake() }
            }
            .onAppear { if shaking { startShake() } }
            .onDisappear { stopShake() }
    }

    private func startShake() {
        stopShake()
        shakeTimer = Timer.scheduledTimer(withTimeInterval: 0.08, repeats: true) { _ in
            DispatchQueue.main.async {
                withAnimation(.linear(duration: 0.06)) {
                    offset = CGFloat.random(in: -2.5...2.5)
                }
            }
        }
    }

    private func stopShake() {
        shakeTimer?.invalidate()
        shakeTimer = nil
        withAnimation(.easeOut(duration: 0.15)) { offset = 0 }
    }
}
