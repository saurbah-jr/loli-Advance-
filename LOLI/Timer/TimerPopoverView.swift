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
    @ObservedObject var sessionStore: SessionStore
    @State private var selectedMinutes: Int = 0
    @State private var showCustom = false
    @State private var customMinutes: Int = 25
    @State private var elapsedSinceOpen: Int = 0
    @State private var tickTimer: Timer? = nil
    // v2 — contradiction detector
    @State private var vaultHits: [VaultSearch.Hit] = []
    @State private var searchTask: DispatchWorkItem? = nil

    var body: some View {
        VStack(spacing: 12) {
            // v2 — unconfirmed last-session output prompt (if applicable)
            if let unconfirmed = unconfirmedRecentSession {
                outputConfirmationBanner(for: unconfirmed)
            }

            // LOLI pet preview
            RobotEyesView(mood: timerState.mood, phase: .none)
                .frame(width: 120, height: 50)

            // v2 — venture + trail pickers (Life OS tagging)
            HStack(spacing: 6) {
                venturePicker
                trailPicker
            }

            // v2 — contradiction detector hits (vault matches for Y keywords)
            if !vaultHits.isEmpty {
                contradictionHitsView
            }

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

            // v2 — cognitive-time zone label (informational)
            cognitiveZoneLabel

            if showCustom {
                customTimerPicker
            } else {
                durationPicker
            }

            // v2 — start-anyway prompt after 90s of no start (character rule 6)
            if elapsedSinceOpen >= 90 && !timerState.isRunning {
                startAnywayPrompt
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
        .onAppear {
            if timerState.popoverOpenedAt == nil {
                timerState.popoverOpenedAt = Date()
            }
            elapsedSinceOpen = 0
            tickTimer?.invalidate()
            tickTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { _ in
                Task { @MainActor in
                    if let opened = timerState.popoverOpenedAt {
                        elapsedSinceOpen = Int(Date().timeIntervalSince(opened))
                    }
                }
            }
        }
        .onDisappear {
            tickTimer?.invalidate()
            tickTimer = nil
            searchTask?.cancel()
            searchTask = nil
        }
        .onChange(of: timerState.sessionName) { _, newValue in
            scheduleVaultSearch(for: newValue)
        }
    }

    // MARK: - v2 output confirmation

    private var unconfirmedRecentSession: FocusSession? {
        // Show prompt for a recently-completed session that hasn't had its output confirmed yet.
        let cutoff = Date().addingTimeInterval(-30 * 60)  // within last 30 min
        return sessionStore.sessions.first { session in
            session.completed && session.outputExists == nil && session.startTime >= cutoff
        }
    }

    private func outputConfirmationBanner(for session: FocusSession) -> some View {
        VStack(spacing: 6) {
            Text("last session — did Y produce an artifact?")
                .font(.custom(pixelFont, size: 11))
                .foregroundColor(subtleText)
            Text(session.name.prefix(40))
                .font(.custom(pixelFont, size: 13))
                .foregroundColor(darkText)
                .lineLimit(1)
            HStack(spacing: 6) {
                Button {
                    updateOutput(for: session.id, exists: true)
                } label: {
                    Text("✅ YES")
                        .font(.custom(pixelFont, size: 12))
                        .foregroundColor(darkText)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 5)
                }
                .buttonStyle(GlassButtonStyle(isActive: true))
                Button {
                    updateOutput(for: session.id, exists: false)
                } label: {
                    Text("✗ NO")
                        .font(.custom(pixelFont, size: 12))
                        .foregroundColor(mutedText)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 5)
                }
                .buttonStyle(GlassButtonStyle())
            }
        }
        .padding(8)
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(Color.blue.opacity(0.08))
                .overlay(
                    RoundedRectangle(cornerRadius: 8)
                        .stroke(Color.blue.opacity(0.3), lineWidth: 1)
                )
        )
    }

    private func updateOutput(for id: UUID, exists: Bool) {
        guard let idx = sessionStore.sessions.firstIndex(where: { $0.id == id }) else { return }
        var updated = sessionStore.sessions[idx]
        updated.outputExists = exists
        sessionStore.save(updated)
    }

    // MARK: - v2 contradiction detector

    private func scheduleVaultSearch(for query: String) {
        searchTask?.cancel()
        let trimmed = query.trimmingCharacters(in: .whitespaces)
        guard trimmed.count >= 6 else {
            vaultHits = []
            return
        }
        let task = DispatchWorkItem {
            let keywords = VaultSearch.tokenize(trimmed)
            let results = VaultSearch.search(keywords: keywords, limit: 3)
            DispatchQueue.main.async {
                vaultHits = results
            }
        }
        searchTask = task
        // 600ms debounce + run on background queue
        DispatchQueue.global(qos: .userInitiated).asyncAfter(deadline: .now() + 0.6, execute: task)
    }

    private var contradictionHitsView: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("🔍 past vault entries mention this — check before re-deriving")
                .font(.custom(pixelFont, size: 11))
                .foregroundColor(subtleText)
                .tracking(0.5)
            ForEach(vaultHits.prefix(3)) { hit in
                VStack(alignment: .leading, spacing: 1) {
                    Text(hit.displayName)
                        .font(.custom(pixelFont, size: 12))
                        .foregroundColor(darkText)
                        .lineLimit(1)
                    Text(hit.snippet)
                        .font(.custom(pixelFont, size: 10))
                        .foregroundColor(mutedText)
                        .lineLimit(1)
                }
                .padding(.vertical, 2)
                .padding(.horizontal, 6)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(
                    RoundedRectangle(cornerRadius: 5)
                        .fill(Color.white.opacity(0.3))
                )
            }
        }
        .padding(6)
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(Color.purple.opacity(0.08))
                .overlay(
                    RoundedRectangle(cornerRadius: 8)
                        .stroke(Color.purple.opacity(0.3), lineWidth: 1)
                )
        )
    }

    // MARK: - v2 cognitive zone label

    private var cognitiveZoneLabel: some View {
        HStack(spacing: 4) {
            Text(zoneEmoji)
                .font(.system(size: 10))
            Text(zoneText)
                .font(.custom(pixelFont, size: 10))
                .foregroundColor(subtleText)
                .tracking(0.5)
            Spacer()
            if elapsedSinceOpen >= 30 {
                Text("choosing: \(elapsedSinceOpen)s")
                    .font(.custom(pixelFont, size: 10))
                    .foregroundColor(elapsedSinceOpen >= 60
                        ? Color(red: 0.85, green: 0.4, blue: 0.0)
                        : subtleText)
            }
        }
        .padding(.horizontal, 2)
    }

    private var currentHour: Int {
        Calendar.current.component(.hour, from: Date())
    }

    private var zoneEmoji: String {
        if currentHour < 14 { return "💪" }       // deep work zone
        if currentHour < 18 { return "⚡" }       // execution zone
        return "🌙"                                // low-IQ zone
    }

    private var zoneText: String {
        if currentHour < 14 { return "DEEP WORK ZONE" }
        if currentHour < 18 { return "EXECUTION ZONE" }
        return "LOW-IQ ZONE · admin only"
    }

    // MARK: - v2 start-anyway prompt

    private var startAnywayPrompt: some View {
        VStack(spacing: 6) {
            Text("90s in — still picking. character rule 6:")
                .font(.custom(pixelFont, size: 11))
                .foregroundColor(subtleText)
            Text("blocks feel heavier than they are. start anyway?")
                .font(.custom(pixelFont, size: 11))
                .foregroundColor(mutedText)
            Button {
                timerState.start(minutes: 15)
            } label: {
                Text("START UGLY · 15 MIN")
                    .font(.custom(pixelFont, size: 13))
                    .foregroundColor(darkText)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6)
            }
            .buttonStyle(GlassButtonStyle(isActive: true))
        }
        .padding(.vertical, 4)
        .padding(.horizontal, 8)
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(Color.yellow.opacity(0.12))
                .overlay(
                    RoundedRectangle(cornerRadius: 8)
                        .stroke(Color.yellow.opacity(0.35), lineWidth: 1)
                )
        )
    }

    // MARK: - v2 Life OS Pickers

    private var venturePicker: some View {
        Menu {
            Button("— none —") { timerState.selectedVenture = nil }
            ForEach(Venture.allCases) { v in
                Button {
                    timerState.selectedVenture = v.rawValue
                } label: {
                    Text("\(v.emoji) \(v.displayName)")
                }
            }
        } label: {
            HStack(spacing: 4) {
                Text(ventureLabel)
                    .font(.custom(pixelFont, size: 12))
                    .foregroundColor(timerState.selectedVenture != nil ? darkText : mutedText)
                    .lineLimit(1)
                Image(systemName: "chevron.down")
                    .font(.system(size: 8))
                    .foregroundColor(subtleText)
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 5)
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(GlassButtonStyle(isActive: timerState.selectedVenture != nil))
    }

    private var trailPicker: some View {
        Menu {
            Button("— none —") { timerState.selectedTrail = nil }
            ForEach(Trail.allCases) { t in
                Button {
                    timerState.selectedTrail = t.rawValue
                } label: {
                    Text("\(t.identity.emoji) \(t.displayName)")
                }
            }
        } label: {
            HStack(spacing: 4) {
                Text(trailLabel)
                    .font(.custom(pixelFont, size: 12))
                    .foregroundColor(timerState.selectedTrail != nil ? darkText : mutedText)
                    .lineLimit(1)
                Image(systemName: "chevron.down")
                    .font(.system(size: 8))
                    .foregroundColor(subtleText)
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 5)
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(GlassButtonStyle(isActive: timerState.selectedTrail != nil))
    }

    private var ventureLabel: String {
        if let v = timerState.selectedVenture, let ven = Venture(rawValue: v) {
            return "\(ven.emoji) \(ven.displayName)"
        }
        return "▾ VENTURE"
    }

    private var trailLabel: String {
        if let t = timerState.selectedTrail, let trail = Trail(rawValue: t) {
            return "\(trail.identity.emoji) \(trail.displayName)"
        }
        return "▾ TRAIL"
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
