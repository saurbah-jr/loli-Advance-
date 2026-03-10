import SwiftUI

private let pixelFont = "VT323-Regular"

struct DashboardView: View {
    @ObservedObject var store: SessionStore
    @State private var selectedTab = 0

    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                Text("FOCUS DASHBOARD")
                    .font(.custom(pixelFont, size: 28))
                    .foregroundColor(.white)
                Spacer()
                Text("Score: \(Int(store.averageFocusScore(days: 7)))%")
                    .font(.custom(pixelFont, size: 22))
                    .foregroundColor(scoreColor(store.averageFocusScore(days: 7)))
            }
            .padding()
            .background(Color.black.opacity(0.3))

            // Tab selector
            HStack(spacing: 0) {
                tabButton("TODAY", index: 0)
                tabButton("HISTORY", index: 1)
                tabButton("DISTRACTIONS", index: 2)
                tabButton("FOCUS HACKS", index: 3)
            }
            .padding(.horizontal)
            .padding(.top, 8)

            Divider().background(Color.white.opacity(0.2))

            // Content
            ScrollView {
                switch selectedTab {
                case 0: todayView
                case 1: historyView
                case 2: distractionsView
                case 3: focusHacksView
                default: todayView
                }
            }
        }
        .background(Color(nsColor: .windowBackgroundColor))
        .frame(minWidth: 500, minHeight: 400)
    }

    // MARK: - Tab Button

    private func tabButton(_ title: String, index: Int) -> some View {
        Button {
            withAnimation(.easeInOut(duration: 0.15)) { selectedTab = index }
        } label: {
            Text(title)
                .font(.custom(pixelFont, size: 16))
                .foregroundColor(selectedTab == index ? .white : .white.opacity(0.4))
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(
                    RoundedRectangle(cornerRadius: 6)
                        .fill(selectedTab == index ? Color.white.opacity(0.1) : Color.clear)
                )
        }
        .buttonStyle(.plain)
    }

    // MARK: - Today View

    private var todayView: some View {
        VStack(alignment: .leading, spacing: 16) {
            // Stats row
            HStack(spacing: 16) {
                statCard("SESSIONS", value: "\(store.todaySessions().count)")
                statCard("FOCUSED", value: "\(todayFocusedMinutes())m")
                statCard("DISTRACTIONS", value: "\(todayDistractions())")
                statCard("SCORE", value: "\(Int(todayScore()))%")
            }

            // Session list
            Text("TODAY'S SESSIONS")
                .font(.custom(pixelFont, size: 18))
                .foregroundColor(.white.opacity(0.7))

            if store.todaySessions().isEmpty {
                Text("No sessions yet. Start a focus session!")
                    .font(.custom(pixelFont, size: 16))
                    .foregroundColor(.white.opacity(0.3))
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(.vertical, 40)
            } else {
                ForEach(store.todaySessions()) { session in
                    sessionRow(session)
                }
            }
        }
        .padding()
    }

    // MARK: - History View

    private var historyView: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 16) {
                statCard("THIS WEEK", value: "\(store.weekSessions().count) sessions")
                statCard("TOTAL FOCUS", value: "\(store.totalFocusedMinutes(days: 7))m")
                statCard("AVG SCORE", value: "\(Int(store.averageFocusScore(days: 7)))%")
            }

            Text("ALL SESSIONS")
                .font(.custom(pixelFont, size: 18))
                .foregroundColor(.white.opacity(0.7))

            ForEach(store.sessions.prefix(50)) { session in
                sessionRow(session)
            }
        }
        .padding()
    }

    // MARK: - Distractions View

    private var distractionsView: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("TOP DISTRACTING APPS (7 DAYS)")
                .font(.custom(pixelFont, size: 18))
                .foregroundColor(.white.opacity(0.7))

            let topApps = store.topDistractingApps(days: 7)
            if topApps.isEmpty {
                Text("No distraction data yet. Complete some focus sessions!")
                    .font(.custom(pixelFont, size: 16))
                    .foregroundColor(.white.opacity(0.3))
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(.vertical, 40)
            } else {
                ForEach(Array(topApps.prefix(10).enumerated()), id: \.offset) { index, app in
                    appDistractionRow(rank: index + 1, app: app.app, count: app.count, seconds: app.totalSeconds)
                }
            }

            Divider().background(Color.white.opacity(0.1))

            Text("RECENT DISTRACTIONS")
                .font(.custom(pixelFont, size: 18))
                .foregroundColor(.white.opacity(0.7))

            let recentDistractions = store.todaySessions()
                .flatMap(\.distractions)
                .sorted { $0.timestamp > $1.timestamp }

            if recentDistractions.isEmpty {
                Text("Clean slate today!")
                    .font(.custom(pixelFont, size: 16))
                    .foregroundColor(.white.opacity(0.3))
                    .padding(.vertical, 20)
            } else {
                ForEach(recentDistractions.prefix(20)) { distraction in
                    distractionRow(distraction)
                }
            }
        }
        .padding()
    }

    // MARK: - Focus Hacks View

    private var focusHacksView: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("PERSONALIZED FOCUS HACKS")
                .font(.custom(pixelFont, size: 18))
                .foregroundColor(.white.opacity(0.7))

            let tips = FocusHacksEngine.generateTips(from: store)
            ForEach(tips) { tip in
                tipCard(tip)
            }
        }
        .padding()
    }

    // MARK: - Components

    private func statCard(_ title: String, value: String) -> some View {
        VStack(spacing: 4) {
            Text(value)
                .font(.custom(pixelFont, size: 24))
                .foregroundColor(.white)
            Text(title)
                .font(.custom(pixelFont, size: 12))
                .foregroundColor(.white.opacity(0.4))
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(Color.white.opacity(0.05))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(Color.white.opacity(0.1), lineWidth: 1)
        )
    }

    private func sessionRow(_ session: FocusSession) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(session.name)
                    .font(.custom(pixelFont, size: 18))
                    .foregroundColor(.white)
                Text(session.startTime, style: .time)
                    .font(.custom(pixelFont, size: 13))
                    .foregroundColor(.white.opacity(0.4))
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 2) {
                Text(session.formattedDuration)
                    .font(.custom(pixelFont, size: 18))
                    .foregroundColor(.white.opacity(0.7))
                HStack(spacing: 8) {
                    Text("\(session.distractionCount) distractions")
                        .font(.custom(pixelFont, size: 13))
                        .foregroundColor(.white.opacity(0.3))
                    Text("\(Int(session.focusScore))%")
                        .font(.custom(pixelFont, size: 14))
                        .foregroundColor(scoreColor(session.focusScore))
                }
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(
            RoundedRectangle(cornerRadius: 6)
                .fill(Color.white.opacity(0.03))
        )
    }

    private func appDistractionRow(rank: Int, app: String, count: Int, seconds: Int) -> some View {
        HStack {
            Text("#\(rank)")
                .font(.custom(pixelFont, size: 16))
                .foregroundColor(.white.opacity(0.3))
                .frame(width: 30)
            Text(app)
                .font(.custom(pixelFont, size: 18))
                .foregroundColor(.white)
            Spacer()
            Text("\(count) switches")
                .font(.custom(pixelFont, size: 14))
                .foregroundColor(.orange)
            Text("~\(seconds / 60)m lost")
                .font(.custom(pixelFont, size: 14))
                .foregroundColor(.red.opacity(0.7))
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(
            RoundedRectangle(cornerRadius: 6)
                .fill(Color.white.opacity(0.03))
        )
    }

    private func distractionRow(_ record: DistractionRecord) -> some View {
        HStack {
            Image(systemName: record.type == .appSwitch ? "arrow.left.arrow.right" : "eye.slash")
                .font(.system(size: 11))
                .foregroundColor(.white.opacity(0.3))
            Text(record.type == .appSwitch ? "Switched to \(record.toApp)" : "Looked away")
                .font(.custom(pixelFont, size: 15))
                .foregroundColor(.white.opacity(0.7))
            Spacer()
            Text(record.timestamp, style: .time)
                .font(.custom(pixelFont, size: 13))
                .foregroundColor(.white.opacity(0.3))
            if record.durationSeconds > 0 {
                Text("\(record.durationSeconds)s")
                    .font(.custom(pixelFont, size: 13))
                    .foregroundColor(.red.opacity(0.5))
            }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
    }

    private func tipCard(_ tip: FocusTip) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(tip.category.rawValue)
                    .font(.custom(pixelFont, size: 12))
                    .foregroundColor(categoryColor(tip.category))
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(
                        RoundedRectangle(cornerRadius: 4)
                            .fill(categoryColor(tip.category).opacity(0.15))
                    )
                Spacer()
            }
            Text(tip.title)
                .font(.custom(pixelFont, size: 20))
                .foregroundColor(.white)
            Text(tip.description)
                .font(.custom(pixelFont, size: 15))
                .foregroundColor(.white.opacity(0.6))
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(Color.white.opacity(0.05))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(Color.white.opacity(0.08), lineWidth: 1)
        )
    }

    // MARK: - Helpers

    private func scoreColor(_ score: Double) -> Color {
        if score >= 80 { return .green }
        if score >= 60 { return .yellow }
        return .red
    }

    private func categoryColor(_ cat: FocusTip.Category) -> Color {
        switch cat {
        case .pattern: return .cyan
        case .technique: return .green
        case .environment: return .orange
        case .mindset: return .purple
        }
    }

    private func todayFocusedMinutes() -> Int {
        store.todaySessions().map(\.focusedSeconds).reduce(0, +) / 60
    }

    private func todayDistractions() -> Int {
        store.todaySessions().map(\.distractionCount).reduce(0, +)
    }

    private func todayScore() -> Double {
        let today = store.todaySessions().filter { $0.totalDurationSeconds > 0 }
        guard !today.isEmpty else { return 0 }
        return today.map(\.focusScore).reduce(0, +) / Double(today.count)
    }
}
