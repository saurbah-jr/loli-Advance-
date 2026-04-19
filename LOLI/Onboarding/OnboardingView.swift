import SwiftUI
import AVFoundation

struct OnboardingView: View {
    @State private var step = 0
    var onComplete: () -> Void

    var body: some View {
        VStack(spacing: Theme.s4) {
            IshuMascot(eyeSize: 24, mood: .neutral, framed: false)
                .padding(.top, Theme.s2)

            if step == 0 {
                welcomeStep
            } else {
                readyStep
            }

            // Progress dots
            HStack(spacing: Theme.s1) {
                Rectangle()
                    .fill(step == 0 ? Theme.ink : Theme.inkMuted)
                    .frame(width: 18, height: 3)
                Rectangle()
                    .fill(step == 1 ? Theme.ink : Theme.inkMuted)
                    .frame(width: 18, height: 3)
            }
            .padding(.top, Theme.s1)
        }
        .padding(Theme.s5)
        .frame(width: 300)
    }

    // MARK: - Step 1: Welcome

    private var welcomeStep: some View {
        VStack(spacing: Theme.s3) {
            Text("MEET ISHU")
                .font(Theme.vt323(24))
                .tracking(3)
                .foregroundColor(Theme.ink)

            Text("ISHU watches if you're focused and reacts when you look away.")
                .font(Theme.vt323(14))
                .foregroundColor(Theme.inkMuted)
                .multilineTextAlignment(.center)
                .lineSpacing(2)

            Button {
                AVCaptureDevice.requestAccess(for: .video) { _ in
                    DispatchQueue.main.async {
                        step = 1
                    }
                }
            } label: {
                Text("ALLOW CAMERA")
                    .font(Theme.vt323(14))
                    .tracking(2)
                    .foregroundColor(Theme.ink)
                    .padding(.horizontal, Theme.s4)
                    .padding(.vertical, Theme.s2)
                    .background(Theme.yellow)
                    .overlay(Rectangle().stroke(Theme.ink, lineWidth: Theme.borderHeavy))
                    .shadow(color: Theme.ink, radius: 0, x: -3, y: 3)
            }
            .buttonStyle(.plain)
        }
    }

    // MARK: - Step 2: Ready

    private var readyStep: some View {
        VStack(spacing: Theme.s3) {
            Text("YOU'RE READY")
                .font(Theme.vt323(24))
                .tracking(3)
                .foregroundColor(Theme.ink)

            Text("Double-click the pill to start a focus session.")
                .font(Theme.vt323(14))
                .foregroundColor(Theme.inkMuted)
                .multilineTextAlignment(.center)
                .lineSpacing(2)

            Button {
                UserDefaults.standard.set(true, forKey: "hasCompletedOnboarding")
                Analytics.track("onboardingCompleted")
                onComplete()
            } label: {
                Text("LET'S GO")
                    .font(Theme.vt323(14))
                    .tracking(2)
                    .foregroundColor(Theme.ink)
                    .padding(.horizontal, Theme.s4)
                    .padding(.vertical, Theme.s2)
                    .background(Theme.mint)
                    .overlay(Rectangle().stroke(Theme.ink, lineWidth: Theme.borderHeavy))
                    .shadow(color: Theme.ink, radius: 0, x: -3, y: 3)
            }
            .buttonStyle(.plain)
        }
    }
}
