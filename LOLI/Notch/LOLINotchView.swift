import SwiftUI

private let pixelFont = "VT323-Regular"
private let darkText = Color.black.opacity(0.75)
private let mutedText = Color.black.opacity(0.45)
private let subtleText = Color.black.opacity(0.3)

struct LOLIExpandedView: View {
    @ObservedObject var timerState: TimerState
    @ObservedObject var soundEngine: SoundEngine
    @ObservedObject var notchController: NotchController
    @ObservedObject var lofiPlayer: LofiPlayer
    var onToggle: () -> Void
    @State private var isHovering = false

    var body: some View {
        ZStack(alignment: .topTrailing) {
            VStack(spacing: 4) {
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
                    RobotEyesView(mood: timerState.mood, phase: timerState.distractionPhase)
                        .frame(width: 170, height: 70)

                    if timerState.isRunning {
                        // Session name
                        if !timerState.sessionName.isEmpty && timerState.distractionPhase == .none {
                            Text(timerState.sessionName)
                                .font(.custom(pixelFont, size: 14))
                                .foregroundColor(mutedText)
                                .lineLimit(1)
                        }

                        // Timer display
                        timerDisplay
                            .onTapGesture { onToggle() }

                        // Lofi controls + credit row
                        if timerState.distractionPhase == .none {
                            HStack(spacing: 8) {
                                // Lofi toggle
                                Button {
                                    lofiPlayer.toggle()
                                } label: {
                                    HStack(spacing: 3) {
                                        Text("🎧")
                                            .font(.system(size: 9))
                                        Text(lofiPlayer.isPlaying ? "STOP" : "LOFI")
                                            .font(.custom(pixelFont, size: 11))
                                    }
                                    .foregroundColor(lofiPlayer.isPlaying ? darkText : subtleText)
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .background(
                                        RoundedRectangle(cornerRadius: 4)
                                            .fill(Color.black.opacity(lofiPlayer.isPlaying ? 0.08 : 0.03))
                                    )
                                }
                                .buttonStyle(.plain)

                                // Skip station
                                if lofiPlayer.isPlaying {
                                    Button {
                                        lofiPlayer.nextStation()
                                    } label: {
                                        Text("⏭")
                                            .font(.system(size: 9))
                                            .padding(.horizontal, 4)
                                            .padding(.vertical, 2)
                                            .background(
                                                RoundedRectangle(cornerRadius: 4)
                                                    .fill(Color.black.opacity(0.03))
                                            )
                                    }
                                    .buttonStyle(.plain)

                                    // Station name
                                    Text(lofiPlayer.currentStation?.name ?? "")
                                        .font(.custom(pixelFont, size: 10))
                                        .foregroundColor(subtleText)
                                }

                                Spacer()

                                // Credit
                                Text("Made with \u{2764}\u{FE0F} Litt")
                                    .font(.custom(pixelFont, size: 10))
                                    .foregroundColor(subtleText)
                            }
                            .padding(.top, 2)
                        }
                    }

                    if !timerState.cameraAuthorized {
                        cameraPermissionView
                    }
                }
            }

            if timerState.isRunning {
                Button {
                    lofiPlayer.stop()
                    timerState.stop()
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundColor(mutedText)
                        .frame(width: 16, height: 16)
                        .background(Color.black.opacity(0.06), in: Circle())
                }
                .buttonStyle(.plain)
                .opacity(isHovering ? 1 : 0)
                .animation(.easeInOut(duration: 0.15), value: isHovering)
            }
        }
        .onHover { hovering in
            isHovering = hovering
        }
        .padding(.top, 8)
        .padding(.bottom, 4)
        .padding(.horizontal, 20)
    }

    @ViewBuilder
    private var timerDisplay: some View {
        if timerState.isRunning {
            let isDistracted = timerState.distractionPhase == .angry || timerState.distractionPhase == .critical
            Text(timerState.displayText)
                .font(.custom(pixelFont, size: 29))
                .foregroundColor(isDistracted ? timerState.displayColor : darkText)
                .shadow(color: timerState.distractionPhase == .critical
                    ? Color.red.opacity(0.6) : .clear,
                    radius: timerState.distractionPhase == .critical ? 8 : 0)
                .modifier(ShakeEffect(
                    shaking: timerState.distractionPhase == .critical
                ))
                .opacity(timerState.distractionPhase == .angry ? 0.85 : 1.0)
                .animation(.easeInOut(duration: 0.3), value: timerState.distractionPhase)
        }
    }

    private var cameraPermissionView: some View {
        VStack(spacing: 4) {
            Text("CAMERA NEEDED")
                .font(.custom(pixelFont, size: 14))
                .foregroundColor(.red)
            Button("Open Settings") {
                if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Camera") {
                    NSWorkspace.shared.open(url)
                }
            }
            .font(.custom(pixelFont, size: 14))
            .foregroundColor(.green)
        }
    }
}

// Horizontal shake like a hazard warning
struct ShakeEffect: ViewModifier {
    var shaking: Bool
    @State private var shakeTimer: Timer?
    @State private var offset: CGFloat = 0

    func body(content: Content) -> some View {
        content
            .offset(x: offset)
            .onChange(of: shaking) { _, on in
                if on {
                    startShake()
                } else {
                    stopShake()
                }
            }
            .onAppear {
                if shaking { startShake() }
            }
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

struct LOLICompactLeadingView: View {
    @ObservedObject var timerState: TimerState
    var onToggle: () -> Void

    var body: some View {
        RobotEyesView(mood: timerState.mood, phase: timerState.distractionPhase)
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
                .font(.custom(pixelFont, size: 20))
                .foregroundColor(darkText)
                .onTapGesture { onToggle() }
        }
    }
}
