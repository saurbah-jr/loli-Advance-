import SwiftUI

/// The Ishu mascot — two rounded-square pixel eyes, black with white pupils.
/// Scales from pill-size (12pt eyes) up to notch-hero (32pt eyes).
/// Pupil position reflects mood (center = neutral, left/right/down/up = looking there).
/// Angry variant adds red ink-rectangle brows above each eye.
enum IshuMood {
    case neutral        // pupil centered, slightly up-right
    case lookingDown    // pupil at bottom center (mid-session, looking at timer)
    case angry          // angry red brows + pupil centered
    case critical       // angry brows + shake (caller handles shake)
    case sleepy         // pupil lowered, looks half-asleep
}

struct IshuMascot: View {
    var eyeSize: CGFloat = 32
    var mood: IshuMood = .neutral
    var framed: Bool = true            // wrap in pill-shaped white housing (for notch)
    var showLittBrand: Bool = false    // ignored for mascot itself — used by callers

    // Animation state — blink + idle pupil drift
    @State private var isBlinking: Bool = false
    @State private var driftOffset: UnitPoint = .center
    @State private var blinkTimer: Timer?
    @State private var driftTimer: Timer?

    var pupilSize: CGFloat { max(4, eyeSize * 0.25) }
    var cornerRadius: CGFloat { eyeSize * 0.15 }
    var gap: CGFloat { eyeSize * 0.4 }

    var body: some View {
        let eyes = HStack(spacing: gap) {
            pixelEye(alignment: leftPupilAlignment)
            pixelEye(alignment: rightPupilAlignment)
        }

        if framed {
            eyes
                .padding(.horizontal, eyeSize * 0.6)
                .padding(.vertical, eyeSize * 0.4)
                .background(Theme.white)
                .brutalistBorder(width: Theme.borderHeavy)
                .hardShadow()
                .onAppear { startAnimations() }
                .onDisappear { stopAnimations() }
        } else {
            eyes
                .onAppear { startAnimations() }
                .onDisappear { stopAnimations() }
        }
    }

    // MARK: - Blink + drift lifecycle

    private func startAnimations() {
        // Blink every 3-5 seconds
        blinkTimer = Timer.scheduledTimer(withTimeInterval: Double.random(in: 3...5), repeats: false) { _ in
            blink()
        }
        // Idle pupil drift every 2-4 seconds (only when neutral — angry/critical stay locked)
        driftTimer = Timer.scheduledTimer(withTimeInterval: Double.random(in: 2...4), repeats: false) { _ in
            drift()
        }
    }

    private func stopAnimations() {
        blinkTimer?.invalidate()
        driftTimer?.invalidate()
        blinkTimer = nil
        driftTimer = nil
    }

    private func blink() {
        withAnimation(.easeInOut(duration: 0.08)) { isBlinking = true }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) {
            withAnimation(.easeInOut(duration: 0.08)) { isBlinking = false }
        }
        // Schedule next blink
        blinkTimer = Timer.scheduledTimer(withTimeInterval: Double.random(in: 3...5), repeats: false) { _ in
            blink()
        }
    }

    private func drift() {
        // Only drift when neutral — angry/critical need locked gaze
        guard mood == .neutral || mood == .lookingDown else {
            driftTimer = Timer.scheduledTimer(withTimeInterval: Double.random(in: 2...4), repeats: false) { _ in
                drift()
            }
            return
        }
        let xs: [CGFloat] = [0.25, 0.5, 0.75]
        let ys: [CGFloat] = [0.2, 0.4, 0.6]
        withAnimation(.easeInOut(duration: 0.5)) {
            driftOffset = UnitPoint(
                x: xs.randomElement() ?? 0.5,
                y: ys.randomElement() ?? 0.4
            )
        }
        driftTimer = Timer.scheduledTimer(withTimeInterval: Double.random(in: 2...4), repeats: false) { _ in
            drift()
        }
    }

    // MARK: Pupil positioning

    private var leftPupilAlignment: UnitPoint {
        switch mood {
        case .neutral:     return driftOffset
        case .lookingDown: return UnitPoint(x: 0.5, y: 0.8)
        case .angry, .critical: return UnitPoint(x: 0.75, y: 0.5)
        case .sleepy:      return UnitPoint(x: 0.5, y: 0.85)
        }
    }

    private var rightPupilAlignment: UnitPoint {
        switch mood {
        case .neutral:     return driftOffset
        case .lookingDown: return UnitPoint(x: 0.5, y: 0.8)
        case .angry, .critical: return UnitPoint(x: 0.25, y: 0.5)
        case .sleepy:      return UnitPoint(x: 0.5, y: 0.85)
        }
    }

    // MARK: One eye

    @ViewBuilder
    private func pixelEye(alignment: UnitPoint) -> some View {
        ZStack(alignment: .topLeading) {
            RoundedRectangle(cornerRadius: cornerRadius)
                .fill(Theme.ink)
                .frame(
                    width: eyeSize,
                    height: isBlinking ? eyeSize * 0.1 : eyeSize
                )
                .offset(y: isBlinking ? eyeSize * 0.45 : 0)

            // Pupil — hidden while blinking
            if !isBlinking {
                GeometryReader { geo in
                    RoundedRectangle(cornerRadius: cornerRadius * 0.4)
                        .fill(Theme.white)
                        .frame(width: pupilSize, height: pupilSize)
                        .offset(
                            x: (geo.size.width - pupilSize) * alignment.x,
                            y: (geo.size.height - pupilSize) * alignment.y
                        )
                }
                .frame(width: eyeSize, height: eyeSize)
            }

            // Angry brow
            if mood == .angry || mood == .critical {
                angryBrow
                    .frame(width: eyeSize * 1.2, height: eyeSize * 0.2)
                    .offset(x: -eyeSize * 0.1, y: -eyeSize * 0.15)
            }
        }
        .frame(width: eyeSize, height: eyeSize)
    }

    @ViewBuilder
    private var angryBrow: some View {
        Rectangle()
            .fill(Theme.red)
            .rotationEffect(.degrees(-14))
    }
}

// MARK: - Shake modifier (for critical state)

struct ShakeEffectView: ViewModifier {
    let shaking: Bool
    @State private var offset: CGFloat = 0
    @State private var shakeTimer: Timer?

    func body(content: Content) -> some View {
        content
            .offset(x: offset)
            .onChange(of: shaking) { _, isShaking in
                if isShaking {
                    startShake()
                } else {
                    stopShake()
                }
            }
            .onAppear { if shaking { startShake() } }
            .onDisappear { stopShake() }
    }

    private func startShake() {
        stopShake()
        shakeTimer = Timer.scheduledTimer(withTimeInterval: 0.06, repeats: true) { _ in
            DispatchQueue.main.async {
                withAnimation(.linear(duration: 0.05)) {
                    offset = CGFloat.random(in: -3...3)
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

extension View {
    func shakeWhen(_ shaking: Bool) -> some View {
        modifier(ShakeEffectView(shaking: shaking))
    }
}
