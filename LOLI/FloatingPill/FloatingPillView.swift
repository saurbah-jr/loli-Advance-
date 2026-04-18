import SwiftUI

/// Small always-on-top floating pill per Loli v2 spec (Option A).
/// Shows pixel eyes + timer + detox phase progress (when active) + ❤ Litt branding.
/// Double-tap to expand notch for setup. Draggable by window background.
struct FloatingPillView: View {
    @ObservedObject var timerState: TimerState
    @ObservedObject var detoxTracker: DetoxTracker
    var onExpand: () -> Void
    var onStop: () -> Void

    @State private var pulse: Bool = false
    @State private var heartBeat: Bool = false
    @State private var isHovering: Bool = false
    @State private var leakFlash: Bool = false

    private let pixelFont = "VT323-Regular"

    private var pillWidth: CGFloat {
        detoxTracker.isActive ? 240 : 180
    }

    /// Shared shape reused for background, overlays, and border — ensures zero seams.
    private let pillShape = RoundedRectangle(cornerRadius: 14, style: .continuous)

    var body: some View {
        HStack(spacing: 8) {
            // Pixel eyes
            RobotEyesView(mood: timerState.mood, phase: timerState.distractionPhase)
                .frame(width: 52, height: 22)

            // Timer / idle text
            if timerState.isRunning {
                Text(timerState.displayText)
                    .font(.custom(pixelFont, size: 18))
                    .foregroundColor(.black.opacity(0.78))
                    .lineLimit(1)
            } else if !detoxTracker.isActive {
                idleBrandText
            }

            Spacer(minLength: 0)

            // Detox progress (when active)
            if detoxTracker.isActive {
                detoxProgressBadge
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .frame(width: pillWidth, height: 42)
        // Single shared pill shape — app-icon clean glass, no seams
        .background(.ultraThinMaterial, in: pillShape)
        .background(
            LinearGradient(
                colors: [
                    Color.white.opacity(0.60),
                    Color.white.opacity(0.25),
                    Color.white.opacity(0.35)
                ],
                startPoint: .top,
                endPoint: .bottom
            ),
            in: pillShape
        )
        // Inner top-edge highlight (glass reflection) — masked to the pill shape
        .overlay(
            pillShape
                .stroke(
                    LinearGradient(
                        colors: [Color.white.opacity(0.95), Color.white.opacity(0.0)],
                        startPoint: .top,
                        endPoint: .center
                    ),
                    lineWidth: 1
                )
        )
        // Hairline outer border
        .overlay(
            pillShape
                .stroke(Color.white.opacity(0.35), lineWidth: 0.5)
        )
        // Clip any child overflow to the pill shape
        .clipShape(pillShape)
        // App-icon style drop shadow — neutral, soft, no color
        .shadow(color: Color.black.opacity(0.18), radius: 10, x: 0, y: 4)
        .shadow(color: Color.black.opacity(0.08), radius: 2, x: 0, y: 1)
        .scaleEffect(isHovering ? 1.025 : 1.0)
        .animation(.easeInOut(duration: 0.25), value: pillWidth)
        .animation(.easeInOut(duration: 0.15), value: isHovering)
        .onHover { h in isHovering = h }
        // Double-click = expand notch for setup / detail
        .onTapGesture(count: 2) { onExpand() }
        .contextMenu {
            Button("Open Setup / Dashboard") { onExpand() }
            if detoxTracker.isActive {
                Divider()
                Button("🩸 Log Leak (no reset)") { logLeak() }
            }
            if timerState.isRunning {
                Divider()
                Button("Stop Session") { onStop() }
            }
        }
        .onAppear {
            pulse = true
            heartBeat = true
        }
    }

    // MARK: - Idle brand text (❤ Litt)

    private var idleBrandText: some View {
        HStack(spacing: 4) {
            Text("LOLI")
                .font(.custom(pixelFont, size: 14))
                .foregroundColor(.black.opacity(0.55))
                .tracking(1.5)

            Text("·")
                .font(.custom(pixelFont, size: 14))
                .foregroundColor(.black.opacity(0.25))

            Text("❤")
                .font(.system(size: 11))
                .foregroundColor(Color(red: 0.85, green: 0.2, blue: 0.2))
                .scaleEffect(heartBeat ? 1.15 : 1.0)
                .animation(
                    .easeInOut(duration: 0.9).repeatForever(autoreverses: true),
                    value: heartBeat
                )

            Text("LITT")
                .font(.custom(pixelFont, size: 14))
                .foregroundColor(.black.opacity(0.55))
                .tracking(1.5)
        }
    }

    // MARK: - Detox progress badge

    @ViewBuilder
    private var detoxProgressBadge: some View {
        if let day = detoxTracker.currentDay {
            VStack(alignment: .trailing, spacing: 3) {
                // 21-dot progress strip with pulsing current day
                HStack(spacing: 1.5) {
                    ForEach(1...21, id: \.self) { i in
                        Circle()
                            .fill(
                                i <= min(day, 21)
                                    ? phaseColor(for: i)
                                    : Color.black.opacity(0.12)
                            )
                            .frame(
                                width: (i == min(day, 21) && pulse) ? 5 : 3,
                                height: (i == min(day, 21) && pulse) ? 5 : 3
                            )
                            .shadow(
                                color: (i == min(day, 21)) ? phaseColor(for: i).opacity(0.9) : .clear,
                                radius: 2
                            )
                            .animation(
                                .easeInOut(duration: 0.9).repeatForever(autoreverses: true),
                                value: pulse
                            )
                    }
                }

                // Day + ❤ Litt row
                HStack(spacing: 4) {
                    Text(dayLabel(day: day))
                        .font(.custom(pixelFont, size: 11))
                        .foregroundColor(.black.opacity(0.6))
                        .tracking(0.5)

                    Text("·")
                        .font(.custom(pixelFont, size: 11))
                        .foregroundColor(.black.opacity(0.25))

                    Text("❤")
                        .font(.system(size: 8))
                        .foregroundColor(Color(red: 0.85, green: 0.2, blue: 0.2))
                        .scaleEffect(heartBeat ? 1.15 : 1.0)
                        .animation(
                            .easeInOut(duration: 0.9).repeatForever(autoreverses: true),
                            value: heartBeat
                        )

                    Text("LITT")
                        .font(.custom(pixelFont, size: 10))
                        .foregroundColor(.black.opacity(0.4))
                        .tracking(0.5)
                }
            }
        }
    }

    /// Color per 21-day phase — withdrawal → restabilize → recalibration → consolidation → sustained.
    private func phaseColor(for day: Int) -> Color {
        switch day {
        case 1...3:   return Color(red: 0.85, green: 0.2,  blue: 0.2)   // withdrawal — red
        case 4...7:   return Color(red: 0.85, green: 0.5,  blue: 0.0)   // restabilize — orange
        case 8...14:  return Color(red: 0.8,  green: 0.65, blue: 0.0)   // recalibration — yellow
        case 15...21: return Color(red: 0.15, green: 0.7,  blue: 0.3)   // consolidation — green
        default:      return Color(red: 0.2,  green: 0.5,  blue: 0.85)  // sustained — blue
        }
    }

    private func dayLabel(day: Int) -> String {
        if day > 21, let sus = detoxTracker.sustainedDay {
            return "SUS \(sus)"
        }
        return "DAY \(day)/21"
    }

    // MARK: - Leak logging

    private func logLeak() {
        LeakLog.append(detoxDay: detoxTracker.currentDay)
        withAnimation(.easeInOut(duration: 0.2)) { leakFlash = true }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
            withAnimation(.easeInOut(duration: 0.3)) { leakFlash = false }
        }
    }
}
