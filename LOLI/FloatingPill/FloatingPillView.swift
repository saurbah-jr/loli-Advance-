import SwiftUI

/// Always-on-top floating pill, brutalist redesign (Analog Terminal aesthetic).
/// Eyes + timer (or brand) + detox LED strip in a single unified pill.
/// Double-tap to expand notch. Right-click for context menu.
struct FloatingPillView: View {
    @ObservedObject var timerState: TimerState
    @ObservedObject var detoxTracker: DetoxTracker
    var onExpand: () -> Void
    var onStop: () -> Void

    @State private var heartBeat: Bool = false
    @State private var isHovering: Bool = false

    private var pillWidth: CGFloat {
        // 4 states: idle · running-only · detox-only · running+detox
        switch (detoxTracker.isActive, timerState.isRunning) {
        case (false, false): return 150
        case (false, true):  return 195
        case (true, false):  return 215
        case (true, true):   return 255
        }
    }

    // Brutalist: zero radius, sharp rectangle. "Square button floating on screen."

    // MARK: - Color logic

    private var pillFill: Color {
        // White by default. Only distraction states override (orange/red warning).
        switch timerState.distractionPhase {
        case .critical: return Theme.red
        case .angry: return Theme.orange
        default: return Theme.white
        }
    }

    private var pillTextColor: Color {
        timerState.distractionPhase == .critical ? Color.white : Theme.ink
    }

    private var mascotMood: IshuMood {
        switch timerState.distractionPhase {
        case .critical: return .critical
        case .angry: return .angry
        default:
            if timerState.isRunning { return .lookingDown }
            return .neutral
        }
    }

    var body: some View {
        HStack(spacing: Theme.s2) {
            // Mascot eyes (compact)
            IshuMascot(eyeSize: 14, mood: mascotMood, framed: false)

            // Timer + session name (running) OR idle brand
            if timerState.isRunning {
                Text(timerState.displayText)
                    .font(Theme.vt323(18))
                    .foregroundColor(pillTextColor)
                    .lineLimit(1)
                    .fixedSize()

                if !timerState.sessionName.isEmpty {
                    Text("· \(timerState.sessionName)")
                        .font(Theme.vt323(14))
                        .foregroundColor(pillTextColor.opacity(0.75))
                        .lineLimit(1)
                        .truncationMode(.tail)
                        .layoutPriority(-1)
                }
            } else if !detoxTracker.isActive {
                idleBrandText
            }

            Spacer(minLength: 4)

            // Detox strip (when active) — unified pill mode
            if detoxTracker.isActive {
                detoxBadge
            }
        }
        .padding(.horizontal, Theme.s3)
        .padding(.vertical, Theme.s2)
        .frame(width: pillWidth, height: 42)
        .background(pillFill)
        .overlay(
            Rectangle().stroke(Theme.ink, lineWidth: Theme.borderHeavy)
        )
        // Ink shadow block sits BEHIND the pill, offset to bottom-left.
        // Only the uncovered portion (4px strip on bottom + left) is visible.
        .background(
            Rectangle()
                .fill(Theme.ink)
                .offset(x: -4, y: 4)
        )
        .scaleEffect(isHovering ? 1.02 : 1.0)
        .animation(.easeInOut(duration: 0.25), value: pillWidth)
        .animation(.easeInOut(duration: 0.15), value: isHovering)
        .animation(.easeInOut(duration: 0.2), value: pillFill)
        .onHover { h in isHovering = h }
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
        .onAppear { heartBeat = true }
    }

    // MARK: - Idle brand text (ISHU · ♥ LITT)

    private var idleBrandText: some View {
        HStack(spacing: 4) {
            Text("ISHU")
                .font(Theme.vt323(15))
                .tracking(1.5)
                .foregroundColor(Theme.ink)
            Text("·")
                .font(Theme.vt323(15))
                .foregroundColor(Theme.inkMuted)
            beatingHeart(size: 11)
            Text("LITT")
                .font(Theme.vt323(15))
                .tracking(1.5)
                .foregroundColor(Theme.ink)
        }
    }

    private func beatingHeart(size: CGFloat) -> some View {
        Text("♥")
            .font(.system(size: size))
            .foregroundColor(Theme.red)
            .scaleEffect(heartBeat ? 1.18 : 1.0)
            .animation(
                .easeInOut(duration: 0.9).repeatForever(autoreverses: true),
                value: heartBeat
            )
    }

    // MARK: - Detox badge (21-LED strip + day label + heart/litt)

    @ViewBuilder
    private var detoxBadge: some View {
        if let day = detoxTracker.currentDay {
            VStack(alignment: .trailing, spacing: 5) {
                LedStrip21(currentDay: day, dotSize: 4, gap: 1)

                HStack(spacing: 3) {
                    Text(dayLabel(day: day))
                        .font(Theme.vt323(10))
                        .tracking(0.6)
                        .foregroundColor(pillTextColor)
                        .lineLimit(1)
                        .fixedSize()
                    Text("·")
                        .font(Theme.vt323(10))
                        .foregroundColor(pillTextColor.opacity(0.5))
                    beatingHeart(size: 8)
                    Text("LITT")
                        .font(Theme.vt323(9))
                        .tracking(0.6)
                        .foregroundColor(pillTextColor.opacity(0.7))
                        .fixedSize()
                }
            }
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
    }
}
