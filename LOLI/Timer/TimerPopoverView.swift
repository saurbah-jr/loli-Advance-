import SwiftUI

private let pixelFont = "VT323-Regular"
private let darkText = Color.black.opacity(0.8)
private let mutedText = Color.black.opacity(0.5)
private let subtleText = Color.black.opacity(0.3)

// Glass button style
struct GlassButtonStyle: ButtonStyle {
    var isActive: Bool = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .background(
                ZStack {
                    RoundedRectangle(cornerRadius: 8)
                        .fill(.ultraThinMaterial)
                    RoundedRectangle(cornerRadius: 8)
                        .fill(
                            LinearGradient(
                                colors: isActive
                                    ? [Color.white.opacity(0.6), Color.white.opacity(0.25)]
                                    : [Color.white.opacity(0.45), Color.white.opacity(0.15)],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                }
            )
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .stroke(
                        LinearGradient(
                            colors: [.white.opacity(0.9), .white.opacity(0.2)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 1
                    )
            )
            .shadow(color: .black.opacity(0.06), radius: 4, x: 0, y: 2)
            .shadow(color: .white.opacity(0.5), radius: 1, x: 0, y: -1)
            .scaleEffect(configuration.isPressed ? 0.96 : 1.0)
            .animation(.easeOut(duration: 0.1), value: configuration.isPressed)
    }
}

struct TimerPopoverView: View {
    @ObservedObject var timerState: TimerState
    @ObservedObject var soundEngine: SoundEngine
    @ObservedObject var lofiPlayer: LofiPlayer
    @State private var selectedMinutes: Int = 0
    @State private var showCustom = false
    @State private var customMinutes: Int = 25

    var body: some View {
        VStack(spacing: 12) {
            // LOLI pet preview
            RobotEyesView(mood: timerState.mood, phase: .none)
                .frame(width: 120, height: 50)

            // Session name input
            TextField("What are you focusing on?", text: $timerState.sessionName)
                .font(.custom(pixelFont, size: 15))
                .foregroundColor(darkText)
                .textFieldStyle(.plain)
                .padding(.horizontal, 10)
                .padding(.vertical, 7)
                .background(
                    ZStack {
                        RoundedRectangle(cornerRadius: 8)
                            .fill(.ultraThinMaterial)
                        RoundedRectangle(cornerRadius: 8)
                            .fill(
                                LinearGradient(
                                    colors: [Color.white.opacity(0.5), Color.white.opacity(0.2)],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            )
                    }
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 8)
                        .stroke(
                            LinearGradient(
                                colors: [.white.opacity(0.9), .white.opacity(0.2)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: 1
                        )
                )
                .shadow(color: .black.opacity(0.04), radius: 3, y: 2)

            if showCustom {
                customTimerPicker
            } else {
                durationPicker
            }

            // Lofi & Sound controls
            HStack(spacing: 8) {
                // Lofi toggle
                Button {
                    lofiPlayer.toggle()
                } label: {
                    HStack(spacing: 4) {
                        Text("🎧")
                            .font(.system(size: 11))
                        Text(lofiPlayer.isPlaying ? "LOFI ON" : "LOFI")
                            .font(.custom(pixelFont, size: 13))
                            .foregroundColor(lofiPlayer.isPlaying ? darkText : mutedText)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                }
                .buttonStyle(GlassButtonStyle(isActive: lofiPlayer.isPlaying))

                // Skip station
                if lofiPlayer.isPlaying {
                    Button {
                        lofiPlayer.nextStation()
                    } label: {
                        Text("⏭")
                            .font(.system(size: 11))
                            .padding(.horizontal, 8)
                            .padding(.vertical, 5)
                    }
                    .buttonStyle(GlassButtonStyle())
                }

                Spacer()

                // Sound toggle
                Button {
                    soundEngine.soundEnabled.toggle()
                } label: {
                    HStack(spacing: 4) {
                        Text("♪")
                            .font(.custom(pixelFont, size: 14))
                        Text(soundEngine.soundEnabled ? "ON" : "OFF")
                            .font(.custom(pixelFont, size: 13))
                    }
                    .foregroundColor(soundEngine.soundEnabled ? mutedText : subtleText)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 5)
                }
                .buttonStyle(GlassButtonStyle(isActive: soundEngine.soundEnabled))
            }

            // Lofi station name & volume
            if lofiPlayer.isPlaying {
                VStack(spacing: 4) {
                    Text("\(lofiPlayer.currentStation?.emoji ?? "🎧") \(lofiPlayer.currentStation?.name ?? "Lofi")")
                        .font(.custom(pixelFont, size: 12))
                        .foregroundColor(mutedText)

                    Slider(value: Binding(
                        get: { Double(lofiPlayer.volume) },
                        set: { lofiPlayer.setVolume(Float($0)) }
                    ), in: 0...1, step: 0.05)
                    .tint(Color.black.opacity(0.2))
                    .frame(width: 120)
                }
                .padding(.vertical, 4)
                .padding(.horizontal, 12)
                .background(
                    ZStack {
                        RoundedRectangle(cornerRadius: 8)
                            .fill(.ultraThinMaterial)
                        RoundedRectangle(cornerRadius: 8)
                            .fill(Color.white.opacity(0.2))
                    }
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 8)
                        .stroke(Color.white.opacity(0.4), lineWidth: 0.5)
                )
            }

            // Credit
            Text("Made with \u{2764}\u{FE0F} Litt")
                .font(.custom(pixelFont, size: 11))
                .foregroundColor(subtleText)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
    }

    private var durationPicker: some View {
        VStack(spacing: 10) {
            // Duration squares
            HStack(spacing: 6) {
                ForEach([0, 15, 25, 45, 60], id: \.self) { mins in
                    durationButton(mins)
                }
            }

            // Start button
            Button {
                if selectedMinutes > 0 {
                    timerState.start(minutes: selectedMinutes)
                } else {
                    timerState.startNoTimer()
                }
            } label: {
                Text("START")
                    .font(.custom(pixelFont, size: 18))
                    .foregroundColor(darkText)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 9)
            }
            .buttonStyle(GlassButtonStyle(isActive: true))

            // Custom option
            Button {
                withAnimation(.easeInOut(duration: 0.15)) { showCustom = true }
            } label: {
                Text("CUSTOM")
                    .font(.custom(pixelFont, size: 13))
                    .foregroundColor(subtleText)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 4)
            }
            .buttonStyle(GlassButtonStyle())
        }
    }

    private func durationButton(_ mins: Int) -> some View {
        Button {
            selectedMinutes = mins
        } label: {
            Text(mins == 0 ? "0:00" : "\(mins)")
                .font(.custom(pixelFont, size: mins == 0 ? 15 : 20))
                .foregroundColor(selectedMinutes == mins ? darkText : mutedText)
                .frame(width: 42, height: 42)
        }
        .buttonStyle(GlassButtonStyle(isActive: selectedMinutes == mins))
    }

    private var customTimerPicker: some View {
        VStack(spacing: 10) {
            Text("\(customMinutes)")
                .font(.custom(pixelFont, size: 42))
                .foregroundColor(darkText)

            Text("MINUTES")
                .font(.custom(pixelFont, size: 14))
                .foregroundColor(mutedText)

            Slider(value: Binding(
                get: { Double(customMinutes) },
                set: { customMinutes = Int($0) }
            ), in: 1...120, step: 1)
            .tint(Color.black.opacity(0.2))

            HStack(spacing: 8) {
                Button {
                    withAnimation(.easeInOut(duration: 0.15)) { showCustom = false }
                } label: {
                    Text("BACK")
                        .font(.custom(pixelFont, size: 16))
                        .foregroundColor(mutedText)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 7)
                }
                .buttonStyle(GlassButtonStyle())

                Button {
                    timerState.start(minutes: customMinutes)
                } label: {
                    Text("START")
                        .font(.custom(pixelFont, size: 16))
                        .foregroundColor(darkText)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 7)
                }
                .buttonStyle(GlassButtonStyle(isActive: true))
            }
        }
    }
}
