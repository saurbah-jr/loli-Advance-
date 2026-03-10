import SwiftUI
import Charts

private let pixelFont = "VT323-Regular"

// Dashboard color palette — light glass prism style
private let cardFill = Color.white.opacity(0.55)
private let cardBorder = Color.white.opacity(0.7)
private let primaryText = Color.black.opacity(0.8)
private let secondaryText = Color.black.opacity(0.55)
private let tertiaryText = Color.black.opacity(0.35)

// MARK: - Glass Modifier

struct GlassCard: ViewModifier {
    var cornerRadius: CGFloat = 12
    var padding: CGFloat = 16

    func body(content: Content) -> some View {
        content
            .padding(padding)
            .background(
                ZStack {
                    RoundedRectangle(cornerRadius: cornerRadius)
                        .fill(.ultraThinMaterial)
                    RoundedRectangle(cornerRadius: cornerRadius)
                        .fill(Color.white.opacity(0.25))
                }
            )
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius)
                    .stroke(
                        LinearGradient(
                            colors: [.white.opacity(0.8), .white.opacity(0.3)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 1
                    )
            )
            .shadow(color: .black.opacity(0.08), radius: 10, x: 0, y: 4)
    }
}

extension View {
    func glassCard(cornerRadius: CGFloat = 12, padding: CGFloat = 16) -> some View {
        modifier(GlassCard(cornerRadius: cornerRadius, padding: padding))
    }
}

// MARK: - Dashboard

struct DashboardView: View {
    @ObservedObject var store: SessionStore
    @State private var selectedTab = 0

    var body: some View {
        ZStack {
            // Light prism gradient background
            LinearGradient(
                colors: [
                    Color(red: 0.90, green: 0.92, blue: 0.98),
                    Color(red: 0.88, green: 0.90, blue: 0.96),
                    Color(red: 0.92, green: 0.88, blue: 0.95),
                    Color(red: 0.86, green: 0.92, blue: 0.96)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            // Prism glow accents
            Circle()
                .fill(
                    RadialGradient(
                        colors: [Color.purple.opacity(0.12), Color.clear],
                        center: .center,
                        startRadius: 0,
                        endRadius: 150
                    )
                )
                .frame(width: 300, height: 300)
                .blur(radius: 60)
                .offset(x: -180, y: -80)

            Circle()
                .fill(
                    RadialGradient(
                        colors: [Color.cyan.opacity(0.1), Color.clear],
                        center: .center,
                        startRadius: 0,
                        endRadius: 130
                    )
                )
                .frame(width: 260, height: 260)
                .blur(radius: 50)
                .offset(x: 200, y: 150)

            Circle()
                .fill(
                    RadialGradient(
                        colors: [Color.pink.opacity(0.08), Color.clear],
                        center: .center,
                        startRadius: 0,
                        endRadius: 120
                    )
                )
                .frame(width: 220, height: 220)
                .blur(radius: 50)
                .offset(x: 50, y: 300)

            VStack(spacing: 0) {
                // Header
                HStack {
                    Text("FOCUS DASHBOARD")
                        .font(.custom(pixelFont, size: 30))
                        .foregroundColor(primaryText)
                    Spacer()
                    HStack(spacing: 6) {
                        Circle()
                            .fill(scoreColor(store.averageFocusScore(days: 7)))
                            .frame(width: 8, height: 8)
                        Text("\(Int(store.averageFocusScore(days: 7)))%")
                            .font(.custom(pixelFont, size: 24))
                            .foregroundColor(scoreColor(store.averageFocusScore(days: 7)))
                    }
                    .glassCard(cornerRadius: 8, padding: 8)
                }
                .padding(.horizontal, 20)
                .padding(.top, 16)
                .padding(.bottom, 4)

                // Credit
                HStack {
                    Spacer()
                    Text("Made with \u{2764}\u{FE0F} Litt")
                        .font(.custom(pixelFont, size: 12))
                        .foregroundColor(tertiaryText)
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 8)

                // Tab selector
                HStack(spacing: 4) {
                    tabButton("TODAY", index: 0)
                    tabButton("HISTORY", index: 1)
                    tabButton("DISTRACTIONS", index: 2)
                    tabButton("FOCUS HACKS", index: 3)
                }
                .glassCard(cornerRadius: 10, padding: 4)
                .padding(.horizontal, 20)
                .padding(.bottom, 12)

                // Content
                ScrollView(showsIndicators: false) {
                    switch selectedTab {
                    case 0: todayView
                    case 1: historyView
                    case 2: distractionsView
                    case 3: focusHacksView
                    default: todayView
                    }
                }
            }
        }
        .frame(minWidth: 620, minHeight: 520)
    }

    // MARK: - Tab Button

    private func tabButton(_ title: String, index: Int) -> some View {
        Button {
            withAnimation(.easeInOut(duration: 0.2)) { selectedTab = index }
        } label: {
            Text(title)
                .font(.custom(pixelFont, size: 15))
                .foregroundColor(selectedTab == index ? primaryText : tertiaryText)
                .padding(.horizontal, 14)
                .padding(.vertical, 7)
                .background(
                    Group {
                        if selectedTab == index {
                            RoundedRectangle(cornerRadius: 7)
                                .fill(Color.white.opacity(0.5))
                                .shadow(color: .black.opacity(0.04), radius: 3)
                        }
                    }
                )
        }
        .buttonStyle(.plain)
    }

    // MARK: - Today View

    private var todayView: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 12) {
                glassStatCard("SESSIONS", value: "\(store.todaySessions().count)", color: .cyan)
                glassStatCard("FOCUSED", value: "\(todayFocusedMinutes())m", color: .green)
                glassStatCard("DISTRACTIONS", value: "\(todayDistractions())", color: .orange)
                glassStatCard("SCORE", value: "\(Int(todayScore()))%", color: scoreColor(todayScore()))
            }

            if !store.todaySessions().isEmpty {
                glassChartCard(title: "TODAY'S FOCUS BREAKDOWN") {
                    let focused = todayFocusedMinutes()
                    let distracted = max(1, todayTotalMinutes() - focused)
                    Chart {
                        SectorMark(angle: .value("Focused", focused), innerRadius: .ratio(0.5))
                            .foregroundStyle(Color.green.opacity(0.7))
                            .annotation(position: .overlay) {
                                Text("\(focused)m")
                                    .font(.custom(pixelFont, size: 18))
                                    .foregroundColor(.white)
                                    .shadow(color: .black.opacity(0.3), radius: 2)
                            }
                        SectorMark(angle: .value("Distracted", distracted), innerRadius: .ratio(0.5))
                            .foregroundStyle(Color.red.opacity(0.5))
                            .annotation(position: .overlay) {
                                Text("\(distracted)m")
                                    .font(.custom(pixelFont, size: 18))
                                    .foregroundColor(.white)
                                    .shadow(color: .black.opacity(0.3), radius: 2)
                            }
                    }
                    .frame(height: 180)

                    HStack(spacing: 20) {
                        legendDot(color: .green.opacity(0.7), label: "Focused")
                        legendDot(color: .red.opacity(0.5), label: "Distracted")
                    }
                    .frame(maxWidth: .infinity)
                }
            }

            sectionHeader("TODAY'S SESSIONS")

            if store.todaySessions().isEmpty {
                emptyState("No sessions yet. Start a focus session!")
            } else {
                ForEach(store.todaySessions()) { session in
                    sessionRow(session)
                }
            }
        }
        .padding(20)
    }

    // MARK: - History View

    private var historyView: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 12) {
                glassStatCard("THIS WEEK", value: "\(store.weekSessions().count)", color: .cyan)
                glassStatCard("TOTAL FOCUS", value: "\(store.totalFocusedMinutes(days: 7))m", color: .green)
                glassStatCard("AVG SCORE", value: "\(Int(store.averageFocusScore(days: 7)))%", color: scoreColor(store.averageFocusScore(days: 7)))
            }

            glassChartCard(title: "FOCUS TIME (LAST 7 DAYS)") {
                let daily = store.dailyStats(days: 7)
                Chart(daily) { day in
                    BarMark(
                        x: .value("Day", day.label),
                        y: .value("Minutes", day.focusedMinutes)
                    )
                    .foregroundStyle(Color.green.opacity(0.65))
                    .cornerRadius(5)

                    BarMark(
                        x: .value("Day", day.label),
                        y: .value("Minutes", day.distractedMinutes)
                    )
                    .foregroundStyle(Color.red.opacity(0.45))
                    .cornerRadius(5)
                }
                .chartYAxisLabel("Minutes")
                .chartForegroundStyleScale([
                    "Focused": Color.green.opacity(0.65),
                    "Distracted": Color.red.opacity(0.45)
                ])
                .frame(height: 200)

                HStack(spacing: 20) {
                    legendDot(color: .green.opacity(0.65), label: "Focused")
                    legendDot(color: .red.opacity(0.45), label: "Distracted")
                }
                .frame(maxWidth: .infinity)
            }

            glassChartCard(title: "FOCUS SCORE TREND") {
                let daily = store.dailyStats(days: 7)
                Chart(daily) { day in
                    AreaMark(
                        x: .value("Day", day.label),
                        y: .value("Score", day.focusScore)
                    )
                    .foregroundStyle(
                        LinearGradient(
                            colors: [Color.blue.opacity(0.2), Color.blue.opacity(0.02)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )

                    LineMark(
                        x: .value("Day", day.label),
                        y: .value("Score", day.focusScore)
                    )
                    .foregroundStyle(Color.blue.opacity(0.7))
                    .lineStyle(StrokeStyle(lineWidth: 2.5))

                    PointMark(
                        x: .value("Day", day.label),
                        y: .value("Score", day.focusScore)
                    )
                    .foregroundStyle(Color.blue.opacity(0.8))
                    .symbolSize(30)
                }
                .chartYScale(domain: 0...100)
                .chartYAxisLabel("Score %")
                .frame(height: 180)
            }

            glassChartCard(title: "DISTRACTIONS PER DAY") {
                let daily = store.dailyStats(days: 7)
                Chart(daily) { day in
                    BarMark(
                        x: .value("Day", day.label),
                        y: .value("Count", day.distractionCount)
                    )
                    .foregroundStyle(
                        LinearGradient(
                            colors: [Color.orange.opacity(0.7), Color.red.opacity(0.45)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .cornerRadius(5)
                }
                .chartYAxisLabel("Count")
                .frame(height: 160)
            }

            sectionHeader("ALL SESSIONS")

            ForEach(store.sessions.prefix(50)) { session in
                sessionRow(session)
            }
        }
        .padding(20)
    }

    // MARK: - Distractions View

    private var distractionsView: some View {
        VStack(alignment: .leading, spacing: 14) {
            let topApps = store.topDistractingApps(days: 7)
            if !topApps.isEmpty {
                glassChartCard(title: "TOP DISTRACTING APPS (7 DAYS)") {
                    Chart(Array(topApps.prefix(6).enumerated()), id: \.offset) { _, app in
                        BarMark(
                            x: .value("Switches", app.count),
                            y: .value("App", app.app)
                        )
                        .foregroundStyle(
                            LinearGradient(
                                colors: [Color.orange.opacity(0.7), Color.red.opacity(0.45)],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .cornerRadius(5)
                        .annotation(position: .trailing) {
                            Text("\(app.count)x")
                                .font(.custom(pixelFont, size: 14))
                                .foregroundColor(secondaryText)
                        }
                    }
                    .chartXAxisLabel("Times Switched")
                    .frame(height: CGFloat(min(topApps.count, 6)) * 40 + 40)
                }
            }

            glassChartCard(title: "DISTRACTIONS BY HOUR") {
                let hourly = store.hourlyDistractions(days: 7)
                Chart(hourly) { h in
                    BarMark(
                        x: .value("Hour", h.label),
                        y: .value("Count", h.count)
                    )
                    .foregroundStyle(
                        h.count > 10 ? Color.red.opacity(0.6) :
                        h.count > 5 ? Color.orange.opacity(0.55) :
                        Color.yellow.opacity(0.5)
                    )
                    .cornerRadius(4)
                }
                .chartXAxisLabel("Hour of Day")
                .chartYAxisLabel("Distractions")
                .frame(height: 160)

                HStack(spacing: 16) {
                    legendDot(color: .yellow.opacity(0.5), label: "Low")
                    legendDot(color: .orange.opacity(0.55), label: "Medium")
                    legendDot(color: .red.opacity(0.6), label: "High")
                }
                .frame(maxWidth: .infinity)
            }

            if topApps.isEmpty {
                emptyState("No distraction data yet. Complete some focus sessions!")
            } else {
                sectionHeader("DISTRACTION LOG")

                ForEach(Array(topApps.prefix(10).enumerated()), id: \.offset) { index, app in
                    appDistractionRow(rank: index + 1, app: app.app, count: app.count, seconds: app.totalSeconds)
                }
            }

            sectionHeader("RECENT DISTRACTIONS")

            let recentDistractions = store.todaySessions()
                .flatMap(\.distractions)
                .sorted { $0.timestamp > $1.timestamp }

            if recentDistractions.isEmpty {
                emptyState("Clean slate today!")
            } else {
                VStack(spacing: 2) {
                    ForEach(recentDistractions.prefix(20)) { distraction in
                        distractionRow(distraction)
                    }
                }
                .glassCard(cornerRadius: 10, padding: 8)
            }
        }
        .padding(20)
    }

    // MARK: - Focus Hacks View

    private var focusHacksView: some View {
        VStack(alignment: .leading, spacing: 14) {
            sectionHeader("PERSONALIZED FOCUS HACKS")

            let tips = FocusHacksEngine.generateTips(from: store)
            ForEach(tips) { tip in
                tipCard(tip)
            }
        }
        .padding(20)
    }

    // MARK: - Glass Components

    private func glassChartCard<Content: View>(title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title)
                .font(.custom(pixelFont, size: 16))
                .foregroundColor(secondaryText)
                .tracking(1)
            content()
        }
        .glassCard()
    }

    private func glassStatCard(_ title: String, value: String, color: Color) -> some View {
        VStack(spacing: 6) {
            Text(value)
                .font(.custom(pixelFont, size: 26))
                .foregroundColor(primaryText)
            Text(title)
                .font(.custom(pixelFont, size: 11))
                .foregroundColor(secondaryText)
                .tracking(0.5)
        }
        .frame(maxWidth: .infinity)
        .glassCard(cornerRadius: 10, padding: 12)
    }

    private func sectionHeader(_ text: String) -> some View {
        Text(text)
            .font(.custom(pixelFont, size: 18))
            .foregroundColor(secondaryText)
            .tracking(1)
            .padding(.top, 4)
    }

    private func emptyState(_ text: String) -> some View {
        Text(text)
            .font(.custom(pixelFont, size: 16))
            .foregroundColor(tertiaryText)
            .frame(maxWidth: .infinity, alignment: .center)
            .padding(.vertical, 40)
            .glassCard()
    }

    private func legendDot(color: Color, label: String) -> some View {
        HStack(spacing: 6) {
            Circle()
                .fill(color)
                .frame(width: 8, height: 8)
            Text(label)
                .font(.custom(pixelFont, size: 13))
                .foregroundColor(secondaryText)
        }
    }

    // MARK: - Row Components

    private func sessionRow(_ session: FocusSession) -> some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 3) {
                Text(session.name)
                    .font(.custom(pixelFont, size: 18))
                    .foregroundColor(primaryText)
                Text(session.startTime, style: .time)
                    .font(.custom(pixelFont, size: 13))
                    .foregroundColor(tertiaryText)
            }
            Spacer()

            // Mini focus bar
            GeometryReader { geo in
                let pct = session.totalDurationSeconds > 0
                    ? CGFloat(session.focusedSeconds) / CGFloat(session.totalDurationSeconds)
                    : 0
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 3)
                        .fill(Color.red.opacity(0.2))
                        .frame(width: geo.size.width, height: 6)
                    RoundedRectangle(cornerRadius: 3)
                        .fill(
                            LinearGradient(
                                colors: [.green.opacity(0.7), .green.opacity(0.5)],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(width: geo.size.width * pct, height: 6)
                }
                .frame(height: geo.size.height)
            }
            .frame(width: 80, height: 20)

            VStack(alignment: .trailing, spacing: 3) {
                Text(session.formattedDuration)
                    .font(.custom(pixelFont, size: 18))
                    .foregroundColor(secondaryText)
                HStack(spacing: 8) {
                    Text("\(session.distractionCount) dist.")
                        .font(.custom(pixelFont, size: 13))
                        .foregroundColor(tertiaryText)
                    Text("\(Int(session.focusScore))%")
                        .font(.custom(pixelFont, size: 14))
                        .foregroundColor(scoreColor(session.focusScore))
                }
            }
        }
        .glassCard(cornerRadius: 8, padding: 10)
    }

    private func appDistractionRow(rank: Int, app: String, count: Int, seconds: Int) -> some View {
        HStack {
            Text("#\(rank)")
                .font(.custom(pixelFont, size: 16))
                .foregroundColor(tertiaryText)
                .frame(width: 30)
            Text(app)
                .font(.custom(pixelFont, size: 18))
                .foregroundColor(primaryText)
            Spacer()
            Text("\(count) switches")
                .font(.custom(pixelFont, size: 14))
                .foregroundColor(Color(red: 0.85, green: 0.5, blue: 0.0))
            Text("~\(seconds / 60)m lost")
                .font(.custom(pixelFont, size: 14))
                .foregroundColor(Color(red: 0.85, green: 0.2, blue: 0.2))
        }
        .glassCard(cornerRadius: 8, padding: 10)
    }

    private func distractionRow(_ record: DistractionRecord) -> some View {
        HStack {
            Image(systemName: record.type == .appSwitch ? "arrow.left.arrow.right" : "eye.slash")
                .font(.system(size: 11))
                .foregroundColor(tertiaryText)
            Text(record.type == .appSwitch ? "Switched to \(record.toApp)" : "Looked away")
                .font(.custom(pixelFont, size: 15))
                .foregroundColor(secondaryText)
            Spacer()
            Text(record.timestamp, style: .time)
                .font(.custom(pixelFont, size: 13))
                .foregroundColor(tertiaryText)
            if record.durationSeconds > 0 {
                Text("\(record.durationSeconds)s")
                    .font(.custom(pixelFont, size: 13))
                    .foregroundColor(Color(red: 0.85, green: 0.2, blue: 0.2).opacity(0.7))
            }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 5)
    }

    private func tipCard(_ tip: FocusTip) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(tip.category.rawValue)
                    .font(.custom(pixelFont, size: 12))
                    .foregroundColor(categoryColor(tip.category))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(
                        RoundedRectangle(cornerRadius: 5)
                            .fill(categoryColor(tip.category).opacity(0.12))
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 5)
                            .stroke(categoryColor(tip.category).opacity(0.3), lineWidth: 1)
                    )
                Spacer()
            }
            Text(tip.title)
                .font(.custom(pixelFont, size: 21))
                .foregroundColor(primaryText)
            Text(tip.description)
                .font(.custom(pixelFont, size: 15))
                .foregroundColor(secondaryText)
                .fixedSize(horizontal: false, vertical: true)
                .lineSpacing(2)
        }
        .glassCard()
    }

    // MARK: - Helpers

    private func scoreColor(_ score: Double) -> Color {
        if score >= 80 { return Color(red: 0.15, green: 0.7, blue: 0.3) }
        if score >= 60 { return Color(red: 0.8, green: 0.65, blue: 0.0) }
        return Color(red: 0.85, green: 0.2, blue: 0.2)
    }

    private func categoryColor(_ cat: FocusTip.Category) -> Color {
        switch cat {
        case .pattern: return Color(red: 0.0, green: 0.55, blue: 0.7)
        case .technique: return Color(red: 0.15, green: 0.65, blue: 0.3)
        case .environment: return Color(red: 0.8, green: 0.5, blue: 0.0)
        case .mindset: return Color(red: 0.5, green: 0.3, blue: 0.8)
        }
    }

    private func todayFocusedMinutes() -> Int {
        store.todaySessions().map(\.focusedSeconds).reduce(0, +) / 60
    }

    private func todayTotalMinutes() -> Int {
        store.todaySessions().map(\.totalDurationSeconds).reduce(0, +) / 60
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
