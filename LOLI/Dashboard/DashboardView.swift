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
    @ObservedObject var detoxTracker: DetoxTracker
    @ObservedObject var userProtocolStore: UserProtocolStore
    @State private var selectedTab = 0
    @State private var lastReportPath: String? = nil
    @State private var newProtocolName: String = ""
    @State private var newProtocolDays: Int = 21
    @State private var newProtocolEmoji: String = "🛡️"
    @State private var showAddProtocol: Bool = false
    @State private var showDailyGreeting: Bool = DailyGreeting.shouldShow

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
                    tabButton("LIFE OS", index: 4)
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
                    case 4: lifeOSView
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
                .chartXAxis {
                    AxisMarks { _ in
                        AxisValueLabel()
                            .foregroundStyle(secondaryText)
                    }
                }
                .chartYAxis {
                    AxisMarks { _ in
                        AxisGridLine()
                        AxisValueLabel()
                            .foregroundStyle(secondaryText)
                    }
                }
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
                .chartXAxis {
                    AxisMarks { _ in
                        AxisValueLabel()
                            .foregroundStyle(secondaryText)
                    }
                }
                .chartYAxis {
                    AxisMarks { _ in
                        AxisGridLine()
                        AxisValueLabel()
                            .foregroundStyle(secondaryText)
                    }
                }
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
                .chartXAxis {
                    AxisMarks { _ in
                        AxisValueLabel()
                            .foregroundStyle(secondaryText)
                    }
                }
                .chartYAxis {
                    AxisMarks { _ in
                        AxisGridLine()
                        AxisValueLabel()
                            .foregroundStyle(secondaryText)
                    }
                }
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
                    .chartXAxis {
                        AxisMarks { _ in
                            AxisValueLabel()
                                .foregroundStyle(secondaryText)
                        }
                    }
                    .chartYAxis {
                        AxisMarks { _ in
                            AxisValueLabel()
                                .foregroundStyle(secondaryText)
                        }
                    }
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
                .chartXAxis {
                    AxisMarks { _ in
                        AxisValueLabel()
                            .foregroundStyle(secondaryText)
                    }
                }
                .chartYAxis {
                    AxisMarks { _ in
                        AxisGridLine()
                        AxisValueLabel()
                            .foregroundStyle(secondaryText)
                    }
                }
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

    // MARK: - Life OS View (v2)

    private var lifeOSView: some View {
        VStack(alignment: .leading, spacing: 14) {
            // v2 — daily K greeting (first open of day only)
            if showDailyGreeting {
                dailyGreetingCard
            }

            // v2 — active block context (from Lil Room Blocks/)
            sectionHeader("ACTIVE BLOCK")
            activeBlockCard

            // v2 — in-progress kanban cards
            sectionHeader("IN-PROGRESS CARDS")
            kanbanCard

            // Detox card
            sectionHeader("DETOX PROTOCOL")
            detoxCard

            // v2 — leak log stats (only if detox ever used)
            if LeakLog.countAll() > 0 {
                sectionHeader("LEAK LOG")
                leakLogCard
            }

            // K rates (last 7 days)
            sectionHeader("K — IDENTITY RATES (7 DAYS)")
            kRatesCard

            // Venture distribution this week
            sectionHeader("VENTURE DISTRIBUTION (7 DAYS)")
            ventureCard

            // Trails walked this week
            sectionHeader("TRAILS WALKED (7 DAYS)")
            trailsCard

            // v2 — custom user protocols (CRUD)
            sectionHeader("PROTOCOLS")
            userProtocolsCard

            // v2 — thinking-tax metric (7-day avg)
            sectionHeader("THINKING-TAX (7 DAYS)")
            thinkingTaxCard

            // Weekly report generator
            sectionHeader("WEEKLY REPORT")
            reportCard
        }
        .padding(20)
    }

    // MARK: - v2 Daily greeting

    private var dailyGreetingCard: some View {
        let yesterdayK = computeYesterdayKRates()
        let dormantIdentities = Identity.allCases.filter { (yesterdayK[$0] ?? 0) == 0 }
        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("☀️ good morning")
                    .font(.custom(pixelFont, size: 18))
                    .foregroundColor(primaryText)
                    .tracking(0.5)
                Spacer()
                Button {
                    DailyGreeting.markShown()
                    withAnimation(.easeInOut(duration: 0.25)) { showDailyGreeting = false }
                } label: {
                    Text("DISMISS")
                        .font(.custom(pixelFont, size: 12))
                        .foregroundColor(tertiaryText)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                }
                .buttonStyle(.plain)
            }

            Text("yesterday's K check")
                .font(.custom(pixelFont, size: 12))
                .foregroundColor(tertiaryText)
                .tracking(0.5)

            HStack(spacing: 16) {
                ForEach(Identity.allCases, id: \.self) { id in
                    let n = yesterdayK[id] ?? 0
                    VStack(spacing: 2) {
                        Text("\(id.emoji) \(n)")
                            .font(.custom(pixelFont, size: 16))
                            .foregroundColor(n > 0 ? primaryText : tertiaryText)
                        Text(id.displayName.uppercased())
                            .font(.custom(pixelFont, size: 10))
                            .foregroundColor(tertiaryText)
                            .tracking(0.5)
                    }
                }
            }

            Divider().padding(.vertical, 4)

            if dormantIdentities.isEmpty {
                Text("all 3 identities walked yesterday. keep the rhythm.")
                    .font(.custom(pixelFont, size: 13))
                    .foregroundColor(secondaryText)
                    .italic()
            } else {
                let names = dormantIdentities.map { "\($0.emoji) \($0.displayName.lowercased())" }.joined(separator: ", ")
                Text("dormant yesterday: \(names). which trail do you walk today?")
                    .font(.custom(pixelFont, size: 13))
                    .foregroundColor(secondaryText)
                    .italic()
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .glassCard()
    }

    private func computeYesterdayKRates() -> [Identity: Int] {
        let calendar = Calendar.current
        guard let yesterdayStart = calendar.date(byAdding: .day, value: -1, to: calendar.startOfDay(for: Date())) else {
            return [:]
        }
        let todayStart = calendar.startOfDay(for: Date())
        let yesterday = store.sessions.filter {
            $0.completed && $0.countsTowardK && $0.kIdentity != nil &&
            $0.startTime >= yesterdayStart && $0.startTime < todayStart
        }
        var counts: [Identity: Int] = [:]
        for s in yesterday {
            guard let id = Identity(rawValue: s.kIdentity!) else { continue }
            counts[id, default: 0] += 1
        }
        return counts
    }

    // MARK: - v2 User protocols CRUD

    private var userProtocolsCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            // Active protocols list
            if userProtocolStore.activeProtocols.isEmpty {
                Text("No custom protocols yet. Add one below — HYROX block, no-phone window, weekly fast, anything time-bound.")
                    .font(.custom(pixelFont, size: 13))
                    .foregroundColor(tertiaryText)
                    .italic()
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                ForEach(userProtocolStore.activeProtocols) { p in
                    HStack(spacing: 8) {
                        Text(p.emoji ?? "·")
                            .font(.system(size: 14))
                        VStack(alignment: .leading, spacing: 2) {
                            Text(p.name)
                                .font(.custom(pixelFont, size: 15))
                                .foregroundColor(primaryText)
                            if let days = p.daysRemaining {
                                Text("\(days) day\(days == 1 ? "" : "s") remaining")
                                    .font(.custom(pixelFont, size: 11))
                                    .foregroundColor(tertiaryText)
                            } else {
                                Text("ongoing")
                                    .font(.custom(pixelFont, size: 11))
                                    .foregroundColor(tertiaryText)
                            }
                        }
                        Spacer()
                        if let prog = p.progress {
                            Text("\(Int(prog * 100))%")
                                .font(.custom(pixelFont, size: 13))
                                .foregroundColor(secondaryText)
                        }
                        Button {
                            userProtocolStore.remove(id: p.id)
                        } label: {
                            Image(systemName: "xmark")
                                .font(.system(size: 9, weight: .bold))
                                .foregroundColor(tertiaryText)
                                .frame(width: 18, height: 18)
                                .background(Color.black.opacity(0.05), in: Circle())
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.vertical, 3)
                }
            }

            Divider()

            // Add new protocol form
            if showAddProtocol {
                addProtocolForm
            } else {
                Button {
                    withAnimation(.easeInOut(duration: 0.15)) { showAddProtocol = true }
                } label: {
                    Text("+ NEW PROTOCOL")
                        .font(.custom(pixelFont, size: 13))
                        .foregroundColor(primaryText)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 6)
                        .background(
                            RoundedRectangle(cornerRadius: 6)
                                .fill(Color.white.opacity(0.4))
                        )
                }
                .buttonStyle(.plain)
            }
        }
        .glassCard()
    }

    private var addProtocolForm: some View {
        VStack(spacing: 8) {
            HStack(spacing: 6) {
                TextField("🛡️", text: $newProtocolEmoji)
                    .font(.system(size: 14))
                    .textFieldStyle(.plain)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 6)
                    .frame(width: 44)
                    .background(
                        RoundedRectangle(cornerRadius: 6)
                            .fill(Color.white.opacity(0.5))
                    )
                TextField("protocol name (e.g. HYROX block)", text: $newProtocolName)
                    .font(.custom(pixelFont, size: 13))
                    .textFieldStyle(.plain)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 6)
                    .background(
                        RoundedRectangle(cornerRadius: 6)
                            .fill(Color.white.opacity(0.5))
                    )
            }

            HStack(spacing: 6) {
                ForEach([7, 14, 21, 30, 60, 90], id: \.self) { d in
                    Button {
                        newProtocolDays = d
                    } label: {
                        Text("\(d)d")
                            .font(.custom(pixelFont, size: 12))
                            .foregroundColor(newProtocolDays == d ? primaryText : tertiaryText)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 5)
                            .background(
                                RoundedRectangle(cornerRadius: 5)
                                    .fill(newProtocolDays == d ? Color.white.opacity(0.6) : Color.white.opacity(0.2))
                            )
                    }
                    .buttonStyle(.plain)
                }
                Button {
                    newProtocolDays = 0
                } label: {
                    Text("∞")
                        .font(.custom(pixelFont, size: 12))
                        .foregroundColor(newProtocolDays == 0 ? primaryText : tertiaryText)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 5)
                        .background(
                            RoundedRectangle(cornerRadius: 5)
                                .fill(newProtocolDays == 0 ? Color.white.opacity(0.6) : Color.white.opacity(0.2))
                        )
                }
                .buttonStyle(.plain)
            }

            HStack(spacing: 8) {
                Button {
                    withAnimation(.easeInOut(duration: 0.15)) {
                        newProtocolName = ""
                        showAddProtocol = false
                    }
                } label: {
                    Text("CANCEL")
                        .font(.custom(pixelFont, size: 12))
                        .foregroundColor(tertiaryText)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 6)
                        .background(
                            RoundedRectangle(cornerRadius: 5)
                                .fill(Color.white.opacity(0.2))
                        )
                }
                .buttonStyle(.plain)

                Button {
                    let name = newProtocolName.trimmingCharacters(in: .whitespaces)
                    guard !name.isEmpty else { return }
                    let start = Date()
                    let end: Date? = newProtocolDays > 0
                        ? Calendar.current.date(byAdding: .day, value: newProtocolDays, to: start)
                        : nil
                    userProtocolStore.add(UserProtocol(
                        name: name,
                        startDate: start,
                        endDate: end,
                        note: nil,
                        emoji: newProtocolEmoji
                    ))
                    withAnimation(.easeInOut(duration: 0.15)) {
                        newProtocolName = ""
                        newProtocolEmoji = "🛡️"
                        newProtocolDays = 21
                        showAddProtocol = false
                    }
                } label: {
                    Text("ADD")
                        .font(.custom(pixelFont, size: 12))
                        .foregroundColor(primaryText)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 6)
                        .background(
                            RoundedRectangle(cornerRadius: 5)
                                .fill(Color.white.opacity(0.6))
                        )
                }
                .buttonStyle(.plain)
                .disabled(newProtocolName.trimmingCharacters(in: .whitespaces).isEmpty)
            }
        }
    }

    // MARK: - v2 Active Block card

    private var activeBlockCard: some View {
        Group {
            if let block = BlockReader.loadActiveBlock() {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("📦 \(block.name)")
                            .font(.custom(pixelFont, size: 18))
                            .foregroundColor(primaryText)
                        Spacer()
                        if !block.dates.isEmpty {
                            Text(block.dates)
                                .font(.custom(pixelFont, size: 13))
                                .foregroundColor(tertiaryText)
                        }
                    }
                    if !block.outcome.isEmpty {
                        Text(block.outcome)
                            .font(.custom(pixelFont, size: 14))
                            .foregroundColor(secondaryText)
                            .italic()
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    if !block.kpis.isEmpty {
                        Divider().padding(.vertical, 4)
                        ForEach(block.kpis) { kpi in
                            HStack(alignment: .top, spacing: 6) {
                                Text("#\(kpi.number)")
                                    .font(.custom(pixelFont, size: 12))
                                    .foregroundColor(tertiaryText)
                                    .frame(width: 28, alignment: .leading)
                                Text(kpi.name)
                                    .font(.custom(pixelFont, size: 13))
                                    .foregroundColor(primaryText)
                                    .lineLimit(1)
                                Spacer()
                                Text(kpi.current)
                                    .font(.custom(pixelFont, size: 12))
                                    .foregroundColor(kpiStateColor(kpi.current))
                                    .lineLimit(1)
                            }
                        }
                    }
                }
                .glassCard()
            } else {
                Text("No active block found in Lil Room Blocks folder.")
                    .font(.custom(pixelFont, size: 14))
                    .foregroundColor(tertiaryText)
                    .italic()
                    .padding(.vertical, 8)
                    .glassCard()
            }
        }
    }

    private func kpiStateColor(_ current: String) -> Color {
        let lower = current.lowercased()
        if lower.contains("done") || lower.contains("✅") { return Color(red: 0.15, green: 0.7, blue: 0.3) }
        if lower == "0" { return Color(red: 0.85, green: 0.2, blue: 0.2) }
        return secondaryText
    }

    // MARK: - v2 Kanban cards

    private var kanbanCard: some View {
        let cards = KanbanReader.loadActiveCards()
        return Group {
            if cards.isEmpty {
                Text("No in-progress cards found in Backlog Kanban.md")
                    .font(.custom(pixelFont, size: 14))
                    .foregroundColor(tertiaryText)
                    .italic()
                    .padding(.vertical, 8)
                    .glassCard()
            } else {
                VStack(alignment: .leading, spacing: 6) {
                    ForEach(cards.prefix(15)) { card in
                        HStack(spacing: 8) {
                            Text(columnDot(card.column))
                                .font(.system(size: 10))
                            Text(card.title)
                                .font(.custom(pixelFont, size: 14))
                                .foregroundColor(primaryText)
                            Spacer()
                            Text(card.column.uppercased())
                                .font(.custom(pixelFont, size: 10))
                                .foregroundColor(tertiaryText)
                                .tracking(0.5)
                        }
                        .padding(.vertical, 3)
                    }
                    if cards.count > 15 {
                        Text("+ \(cards.count - 15) more")
                            .font(.custom(pixelFont, size: 12))
                            .foregroundColor(tertiaryText)
                    }
                }
                .glassCard()
            }
        }
    }

    private func columnDot(_ column: String) -> String {
        let c = column.lowercased()
        if c.contains("in progress") { return "🔵" }
        if c.contains("block") { return "🟡" }
        if c.contains("backlog") { return "⚪️" }
        return "·"
    }

    // MARK: - v2 Leak log card

    private var leakLogCard: some View {
        let total = LeakLog.countAll()
        let week = LeakLog.countRecent(days: 7)
        return VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("🩸 \(week) this week · \(total) all time")
                    .font(.custom(pixelFont, size: 15))
                    .foregroundColor(primaryText)
                Spacer()
                Button {
                    if let url = URL(string: "file://" + NSHomeDirectory() + "/Documents/LifeOS/02_Logs/Loli%20Sessions/detox-leaks.md") {
                        NSWorkspace.shared.open(url)
                    }
                } label: {
                    Text("OPEN LOG")
                        .font(.custom(pixelFont, size: 12))
                        .foregroundColor(secondaryText)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(
                            RoundedRectangle(cornerRadius: 5)
                                .fill(Color.white.opacity(0.4))
                        )
                }
                .buttonStyle(.plain)
            }
            Text("Counter never resets — data, not punishment (rule 4).")
                .font(.custom(pixelFont, size: 12))
                .foregroundColor(tertiaryText)
                .italic()
        }
        .glassCard()
    }

    // MARK: - v2 Thinking-tax card

    private var thinkingTaxCard: some View {
        let recent = store.weekSessions().filter { $0.completed }
        let totalTax = recent.map(\.thinkingTaxSeconds).reduce(0, +)
        let taxMinutes = totalTax / 60
        let avg = recent.isEmpty ? 0 : totalTax / recent.count

        return VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("⏳ \(taxMinutes)m total · \(avg)s avg per session")
                    .font(.custom(pixelFont, size: 15))
                    .foregroundColor(primaryText)
                Spacer()
            }
            Text("Time spent choosing what to do. Character rule 2: thinking ≠ execution.")
                .font(.custom(pixelFont, size: 12))
                .foregroundColor(tertiaryText)
                .italic()
        }
        .glassCard()
    }

    private var detoxCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(detoxTracker.isActive ? "🛡️ DETOX ACTIVE" : "🛡️ DETOX")
                    .font(.custom(pixelFont, size: 16))
                    .foregroundColor(secondaryText)
                    .tracking(1)
                Spacer()
                if detoxTracker.isActive {
                    Button("RESET") { detoxTracker.reset() }
                        .font(.custom(pixelFont, size: 13))
                        .foregroundColor(Color(red: 0.85, green: 0.2, blue: 0.2))
                        .buttonStyle(.plain)
                } else {
                    Button("START 21-DAY") { detoxTracker.start() }
                        .font(.custom(pixelFont, size: 13))
                        .foregroundColor(primaryText)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(
                            RoundedRectangle(cornerRadius: 6)
                                .fill(Color.white.opacity(0.4))
                        )
                        .buttonStyle(.plain)
                }
            }
            if let day = detoxTracker.currentDay {
                if detoxTracker.isInSustained, let susDay = detoxTracker.sustainedDay {
                    Text("Sustained · day \(susDay)")
                        .font(.custom(pixelFont, size: 24))
                        .foregroundColor(primaryText)
                } else {
                    Text("Day \(day) of 21")
                        .font(.custom(pixelFont, size: 24))
                        .foregroundColor(primaryText)
                    detoxDotStrip(day: day)
                }
                if let phase = detoxTracker.phase {
                    Text(phase.rawValue.uppercased())
                        .font(.custom(pixelFont, size: 13))
                        .foregroundColor(tertiaryText)
                        .tracking(1)
                }
                if let msg = detoxTracker.phaseMessage {
                    Text(msg)
                        .font(.custom(pixelFont, size: 14))
                        .foregroundColor(secondaryText)
                        .italic()
                        .fixedSize(horizontal: false, vertical: true)
                }
            } else {
                Text("Not started. 21 days. No resets on leaks — counter keeps climbing. You log, you learn, you don't restart.")
                    .font(.custom(pixelFont, size: 14))
                    .foregroundColor(secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .glassCard()
    }

    private func detoxDotStrip(day: Int) -> some View {
        HStack(spacing: 3) {
            ForEach(1...21, id: \.self) { i in
                Circle()
                    .fill(i <= day ? Color.green.opacity(0.65) : Color.black.opacity(0.15))
                    .frame(width: 8, height: 8)
            }
        }
    }

    private var kRatesCard: some View {
        let weekKQualifying = store.weekSessions()
            .filter { $0.completed && $0.countsTowardK && $0.kIdentity != nil }
        let counts: [Identity: Int] = Dictionary(
            grouping: weekKQualifying,
            by: { Identity(rawValue: $0.kIdentity!) ?? .builder }
        ).mapValues { $0.count }

        return VStack(alignment: .leading, spacing: 10) {
            ForEach(Identity.allCases, id: \.self) { identity in
                let count = counts[identity] ?? 0
                HStack {
                    Text("\(identity.emoji) \(identity.displayName.uppercased())")
                        .font(.custom(pixelFont, size: 16))
                        .foregroundColor(primaryText)
                        .frame(width: 140, alignment: .leading)
                    GeometryReader { geo in
                        let pct = min(1.0, Double(count) / 7.0)
                        ZStack(alignment: .leading) {
                            RoundedRectangle(cornerRadius: 3)
                                .fill(Color.black.opacity(0.08))
                                .frame(height: 8)
                            RoundedRectangle(cornerRadius: 3)
                                .fill(kBarColor(count: count))
                                .frame(width: geo.size.width * pct, height: 8)
                        }
                    }
                    .frame(height: 10)
                    Text("\(count) / 7")
                        .font(.custom(pixelFont, size: 14))
                        .foregroundColor(secondaryText)
                        .frame(width: 56, alignment: .trailing)
                    Text(kStatusLabel(count: count))
                        .font(.custom(pixelFont, size: 12))
                        .foregroundColor(kBarColor(count: count))
                        .frame(width: 90, alignment: .trailing)
                }
            }
        }
        .glassCard()
    }

    private func kBarColor(count: Int) -> Color {
        if count == 0 { return Color(red: 0.85, green: 0.2, blue: 0.2) }
        if count <= 2 { return Color(red: 0.85, green: 0.5, blue: 0.0) }
        return Color(red: 0.15, green: 0.7, blue: 0.3)
    }

    private func kStatusLabel(count: Int) -> String {
        if count == 0 { return "⚠️ DORMANT" }
        if count <= 2 { return "SLIPPING" }
        return "✅ HOLDING"
    }

    private var ventureCard: some View {
        let weekSessions = store.weekSessions().filter { $0.completed && $0.venture != nil }
        let byVenture = Dictionary(grouping: weekSessions, by: { $0.venture! })
            .mapValues { $0.map(\.totalDurationSeconds).reduce(0, +) / 60 }
        let totalMin = byVenture.values.reduce(0, +)

        return VStack(alignment: .leading, spacing: 8) {
            if byVenture.isEmpty {
                Text("No tagged sessions this week. Pick a venture at session start to see distribution.")
                    .font(.custom(pixelFont, size: 14))
                    .foregroundColor(tertiaryText)
                    .italic()
            } else {
                ForEach(byVenture.sorted { $0.value > $1.value }, id: \.key) { (key, min) in
                    let pct = totalMin > 0 ? Int(Double(min) / Double(totalMin) * 100) : 0
                    let v = Venture(rawValue: key)
                    HStack {
                        Text("\(v?.emoji ?? "·") \(v?.displayName ?? key)")
                            .font(.custom(pixelFont, size: 15))
                            .foregroundColor(primaryText)
                            .frame(width: 160, alignment: .leading)
                        GeometryReader { geo in
                            ZStack(alignment: .leading) {
                                RoundedRectangle(cornerRadius: 3)
                                    .fill(Color.black.opacity(0.08))
                                    .frame(height: 6)
                                RoundedRectangle(cornerRadius: 3)
                                    .fill(Color.cyan.opacity(0.6))
                                    .frame(width: geo.size.width * (Double(min) / Double(max(1, totalMin))), height: 6)
                            }
                        }
                        .frame(height: 8)
                        Text("\(min)m")
                            .font(.custom(pixelFont, size: 14))
                            .foregroundColor(secondaryText)
                            .frame(width: 50, alignment: .trailing)
                        Text("\(pct)%")
                            .font(.custom(pixelFont, size: 14))
                            .foregroundColor(tertiaryText)
                            .frame(width: 44, alignment: .trailing)
                    }
                }
            }
        }
        .glassCard()
    }

    private var trailsCard: some View {
        let weekKQ = store.weekSessions().filter { $0.completed && $0.countsTowardK && $0.trail != nil }
        let trailCount = Dictionary(grouping: weekKQ, by: { $0.trail! }).mapValues { $0.count }

        return VStack(alignment: .leading, spacing: 8) {
            if trailCount.isEmpty {
                Text("No trails walked this week. Pick a trail at session start (K-qualifying ≥ 25 min).")
                    .font(.custom(pixelFont, size: 14))
                    .foregroundColor(tertiaryText)
                    .italic()
            } else {
                ForEach(trailCount.sorted { $0.value > $1.value }, id: \.key) { (key, count) in
                    let t = Trail(rawValue: key)
                    HStack {
                        Text("\(t?.identity.emoji ?? "·") \(t?.displayName ?? key)")
                            .font(.custom(pixelFont, size: 15))
                            .foregroundColor(primaryText)
                        Spacer()
                        Text("\(count) step\(count == 1 ? "" : "s")")
                            .font(.custom(pixelFont, size: 14))
                            .foregroundColor(secondaryText)
                    }
                }
            }
        }
        .glassCard()
    }

    private var reportCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Generates a markdown report at ~/Documents/LifeOS/02_Logs/Loli Sessions/Weekly/YYYY-Www.md with summary, K rates, venture split, and trails walked.")
                .font(.custom(pixelFont, size: 13))
                .foregroundColor(secondaryText)
                .fixedSize(horizontal: false, vertical: true)
            HStack {
                Button {
                    if let url = WeeklyReportGenerator.generate(from: store) {
                        lastReportPath = url.path
                    } else {
                        lastReportPath = "— no completed sessions this week —"
                    }
                } label: {
                    Text("GENERATE WEEKLY REPORT")
                        .font(.custom(pixelFont, size: 14))
                        .foregroundColor(primaryText)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 7)
                        .background(
                            RoundedRectangle(cornerRadius: 7)
                                .fill(Color.white.opacity(0.5))
                        )
                }
                .buttonStyle(.plain)
                Spacer()
            }
            if let path = lastReportPath {
                Text(path)
                    .font(.custom(pixelFont, size: 12))
                    .foregroundColor(tertiaryText)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .glassCard()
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
