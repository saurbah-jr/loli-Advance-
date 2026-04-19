import SwiftUI
import Charts

// Dashboard palette — routed through Theme so the whole view inherits the
// Analog Terminal system (cream bg, ink text, mint/yellow/red semantic).
private let cardFill = Theme.surfaceContainer
private let cardBorder = Theme.ink
private let primaryText = Theme.ink
private let secondaryText = Theme.ink.opacity(0.7)
private let tertiaryText = Theme.ink.opacity(0.45)

// MARK: - Brutalist card surface (shared modifier for session rows, charts, empty states)

/// Cream surface with a 2px ink border. No shadow, no radius. Used for the internal
/// card shapes that don't need per-card custom treatment (session rows, chart cards,
/// distraction rows, empty states).
private struct SurfaceCard: ViewModifier {
    var padding: CGFloat = 16

    func body(content: Content) -> some View {
        content
            .padding(padding)
            .background(
                Rectangle()
                    .fill(Theme.surfaceContainer)
                    .overlay(Rectangle().stroke(Theme.ink, lineWidth: Theme.borderStd))
            )
    }
}

extension View {
    fileprivate func surfaceCard(padding: CGFloat = 16) -> some View {
        modifier(SurfaceCard(padding: padding))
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

    // Cached vault reads — avoid synchronous disk I/O on every SwiftUI render.
    // Refreshed on appear and when LIFE OS tab gains focus.
    @State private var cachedBlock: BlockReader.Block? = nil
    @State private var cachedKanban: [KanbanReader.Card] = []
    @State private var cachedLeakTotal: Int = 0
    @State private var cachedLeakWeek: Int = 0

    var body: some View {
        ZStack {
            // Cream base — Analog Terminal canvas
            Theme.bg
                .ignoresSafeArea()

            VStack(spacing: 0) {
                // macOS terminal-style title bar
                macOSTitleBar

                // Tab selector — brutalist switch rack
                HStack(spacing: 3) {
                    tabButton("TODAY", index: 0)
                    tabButton("HISTORY", index: 1)
                    tabButton("DISTRACTIONS", index: 2)
                    tabButton("FOCUS HACKS", index: 3)
                    tabButton("LIFE OS", index: 4)
                }
                .padding(4)
                .background(
                    Rectangle()
                        .fill(Theme.surfaceContainerHigh)
                        .overlay(Rectangle().stroke(Theme.ink, lineWidth: Theme.borderStd))
                )
                .padding(.horizontal, Theme.s5)
                .padding(.top, Theme.s3)
                .padding(.bottom, Theme.s3)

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

                // Credit strip bottom
                HStack {
                    Spacer()
                    HStack(spacing: 3) {
                        Text("made with")
                            .font(Theme.vt323(11))
                            .foregroundColor(tertiaryText)
                        Text("♥")
                            .font(.system(size: 9))
                            .foregroundColor(Theme.red)
                        Text("litt")
                            .font(Theme.vt323(11))
                            .foregroundColor(tertiaryText)
                    }
                }
                .padding(.horizontal, Theme.s5)
                .padding(.vertical, Theme.s2)
                .background(Theme.surfaceContainerHigh)
                .overlay(
                    Rectangle()
                        .frame(height: Theme.borderStd)
                        .foregroundColor(Theme.ink),
                    alignment: .top
                )
            }
        }
        .frame(minWidth: 720, minHeight: 560)
        .onAppear { refreshVaultCache() }
        .onChange(of: selectedTab) { _, newTab in
            // Only refresh when switching INTO the LIFE OS tab — other tabs don't need it.
            if newTab == 4 { refreshVaultCache() }
        }
    }

    /// Synchronous file reads moved off the render path. Called on appear and when
    /// LIFE OS tab gains focus. Runs on main thread (small reads, acceptable once
    /// per tab-switch, not once per re-render).
    private func refreshVaultCache() {
        cachedBlock = BlockReader.loadActiveBlock()
        cachedKanban = KanbanReader.loadActiveCards()
        cachedLeakTotal = LeakLog.countAll()
        cachedLeakWeek = LeakLog.countRecent(days: 7)
    }

    // MARK: - macOS Title Bar (terminal chrome)

    private var macOSTitleBar: some View {
        // Leave ~80pt room on the left where the native traffic lights sit.
        Text("ISHU_MASTER_SYS_v1")
            .font(Theme.vt323(14))
            .tracking(2)
            .foregroundColor(Theme.ink)
            .frame(height: 32)
            .frame(maxWidth: .infinity)
            .background(Theme.surfaceContainerHigh)
            .overlay(
                Rectangle()
                    .frame(height: Theme.borderHeavy)
                    .foregroundColor(Theme.ink),
                alignment: .bottom
            )
    }

    // MARK: - Score chip (brutalist)

    private var scoreChip: some View {
        let score = store.averageFocusScore(days: 7)
        return HStack(spacing: Theme.s2) {
            Text("SCORE")
                .font(Theme.vt323(11))
                .tracking(2)
                .foregroundColor(Theme.inkMuted)
            Text("\(Int(score))%")
                .font(Theme.vt323(22))
                .foregroundColor(scoreColor(score))
        }
        .padding(.horizontal, Theme.s3)
        .padding(.vertical, 4)
        .background(
            Rectangle()
                .fill(Theme.white)
                .overlay(Rectangle().stroke(Theme.ink, lineWidth: Theme.borderStd))
        )
    }

    // MARK: - Tab Button

    private func tabButton(_ title: String, index: Int) -> some View {
        Button {
            withAnimation(.easeInOut(duration: 0.15)) { selectedTab = index }
        } label: {
            Text(title)
                .font(Theme.vt323(14))
                .tracking(1.5)
                .foregroundColor(selectedTab == index ? Theme.ink : Theme.inkMuted)
                .padding(.horizontal, Theme.s2)
                .padding(.vertical, 6)
                .frame(maxWidth: .infinity)
                .background(
                    selectedTab == index
                        ? Theme.mint
                        : Color.clear
                )
                .overlay(
                    selectedTab == index
                        ? Rectangle().stroke(Theme.ink, lineWidth: Theme.borderStd)
                        : nil
                )
        }
        .buttonStyle(.plain)
    }

    // MARK: - Today View

    private var todayView: some View {
        VStack(alignment: .leading, spacing: Theme.s4) {
            // Section title with border-bottom underline + score chip right
            sectionTitleBar("TODAY: FOCUS DASHBOARD", trailing: { AnyView(scoreChip) })

            HStack(spacing: Theme.s3) {
                glassStatCard("SESSIONS", value: "\(store.todaySessions().count)", color: Theme.ink)
                glassStatCard("FOCUSED", value: "\(todayFocusedMinutes())m", color: Theme.ink)
                glassStatCard("DISTRACTIONS", value: "\(todayDistractions())", color: Theme.red)
                glassStatCard("SCORE", value: "\(Int(todayScore()))%", color: Theme.ink, active: true)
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
                                    .font(Theme.vt323(18))
                                    .foregroundColor(.white)
                                    .shadow(color: .black.opacity(0.3), radius: 2)
                            }
                        SectorMark(angle: .value("Distracted", distracted), innerRadius: .ratio(0.5))
                            .foregroundStyle(Color.red.opacity(0.5))
                            .annotation(position: .overlay) {
                                Text("\(distracted)m")
                                    .font(Theme.vt323(18))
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
        VStack(alignment: .leading, spacing: Theme.s4) {
            sectionTitleBar("HISTORY")

            HStack(spacing: Theme.s3) {
                glassStatCard("THIS WEEK", value: "\(store.weekSessions().count)", color: Theme.ink)
                glassStatCard("TOTAL FOCUS", value: "\(store.totalFocusedMinutes(days: 7))m", color: Theme.ink)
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
        VStack(alignment: .leading, spacing: Theme.s4) {
            sectionTitleBar("DISTRACTION LEAKS", titleColor: Theme.red)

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
                                .font(Theme.vt323(14))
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
                .surfaceCard(padding: 8)
            }
        }
        .padding(20)
    }

    // MARK: - Focus Hacks View

    private var focusHacksView: some View {
        VStack(alignment: .leading, spacing: Theme.s4) {
            sectionTitleBar("FOCUS HACKS")

            let tips = FocusHacksEngine.generateTips(from: store)
            let pairs = stride(from: 0, to: tips.count, by: 2).map { i in
                (tips[i], i + 1 < tips.count ? tips[i + 1] : nil)
            }
            ForEach(Array(pairs.enumerated()), id: \.offset) { _, pair in
                HStack(alignment: .top, spacing: Theme.s3) {
                    tipCard(pair.0)
                    if let second = pair.1 {
                        tipCard(second)
                    } else {
                        Color.clear.frame(maxWidth: .infinity)
                    }
                }
            }
        }
        .padding(Theme.s4)
    }

    // MARK: - Life OS View — matches Stitch section 3 with balanced columns

    private var lifeOSView: some View {
        VStack(alignment: .leading, spacing: Theme.s3) {
            // Section banner — ink fill, white text, inline
            HStack {
                Text("LIFE OS")
                    .font(Theme.vt323(22))
                    .tracking(2)
                    .foregroundColor(.white)
                    .padding(.horizontal, Theme.s3)
                    .padding(.vertical, 4)
                    .background(Theme.ink)
                Spacer()
            }

            // Greeting — full width
            if showDailyGreeting {
                dailyGreetingCard
            }

            // Block countdown banner — full width, shows days left until active block ends.
            if let block = cachedBlock,
               let daysLeft = blockDaysLeft(block.dates),
               daysLeft >= 0 {
                BlockCountdownBanner(
                    blockName: blockPillText(block),
                    daysLeft: daysLeft
                )
            }

            // 2-col grid — column A: Active Block + Ventures, column B: Detox + Leak Log.
            // Balances tall Active Block (KPI list) with tall Detox (big number + LED strip)
            // and medium Ventures (bars) with medium Leak Log (text + CTA).
            HStack(alignment: .top, spacing: Theme.s3) {
                VStack(alignment: .leading, spacing: Theme.s3) {
                    activeBlockCard
                    ventureCard
                }
                .frame(maxWidth: .infinity)

                VStack(alignment: .leading, spacing: Theme.s3) {
                    detoxCard
                    if cachedLeakTotal > 0 {
                        leakLogCard
                    }
                }
                .frame(maxWidth: .infinity)
            }

            // K Identity Rates — full width
            kRatesCard

            // 2-col grid — column A: Kanban (capped), column B: Thinking + Report stacked
            HStack(alignment: .top, spacing: Theme.s3) {
                kanbanCard
                    .frame(maxWidth: .infinity)

                VStack(alignment: .leading, spacing: Theme.s3) {
                    thinkingTaxCard
                    reportCard
                }
                .frame(maxWidth: .infinity)
            }

            // Protocols — full width
            userProtocolsCard
        }
        .padding(Theme.s3)
    }

    // MARK: - v2 Daily greeting

    private var dailyGreetingCard: some View {
        let yesterdayK = computeYesterdayKRates()
        let dormantIdentities = Identity.allCases.filter { (yesterdayK[$0] ?? 0) == 0 }
        let passedAll = dormantIdentities.isEmpty
        return HStack(alignment: .center, spacing: Theme.s3) {
            VStack(alignment: .leading, spacing: 6) {
                Text("☀ good morning, litt")
                    .font(Theme.vt323(24))
                    .foregroundColor(Theme.ink)
                HStack(spacing: Theme.s2) {
                    if passedAll {
                        Text("✓ Yesterday's K check passed")
                            .font(Theme.vt323(13))
                            .foregroundColor(Color(red: 0.0, green: 0.43, blue: 0.13))
                    } else {
                        Text("✓ Yesterday's K check logged")
                            .font(Theme.vt323(13))
                            .foregroundColor(Color(red: 0.0, green: 0.43, blue: 0.13))
                        Text("|")
                            .font(Theme.vt323(13))
                            .foregroundColor(Theme.inkMuted)
                        let names = dormantIdentities.map { $0.displayName.capitalized }.joined(separator: ", ")
                        Text("△ \(names) identity dormant")
                            .font(Theme.vt323(13))
                            .foregroundColor(Theme.red)
                    }
                }
            }
            Spacer()
            Button {
                DailyGreeting.markShown()
                withAnimation(.easeInOut(duration: 0.25)) { showDailyGreeting = false }
            } label: {
                Text("×")
                    .font(Theme.vt323(16))
                    .foregroundColor(Theme.inkMuted)
                    .frame(width: 22, height: 22)
                    .background(Theme.surfaceContainer)
                    .overlay(Rectangle().stroke(Theme.ink, lineWidth: Theme.borderStd))
            }
            .buttonStyle(.plain)
        }
        .padding(Theme.s3)
        .frame(maxWidth: .infinity)
        .background(
            Rectangle()
                .fill(Theme.white)
                .overlay(Rectangle().stroke(Theme.ink, lineWidth: Theme.borderStd))
        )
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
        VStack(alignment: .leading, spacing: Theme.s3) {
            engravedLabel("ACTIVE PROTOCOLS")

            if userProtocolStore.activeProtocols.isEmpty {
                Text("No custom protocols yet. Add one below.")
                    .font(Theme.vt323(13))
                    .foregroundColor(Theme.inkMuted)
                    .italic()
                    .padding(.vertical, Theme.s2)
            } else {
                // 3-up tile grid
                let cols = [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())]
                LazyVGrid(columns: cols, spacing: Theme.s2) {
                    ForEach(userProtocolStore.activeProtocols) { p in
                        HStack(spacing: 4) {
                            Text(p.name.uppercased())
                                .font(Theme.vt323(12))
                                .tracking(1)
                                .foregroundColor(Theme.ink)
                                .lineLimit(1)
                                .minimumScaleFactor(0.7)
                            Spacer(minLength: 0)
                            if let days = p.daysRemaining {
                                Text("\(days)D")
                                    .font(Theme.vt323(10))
                                    .foregroundColor(Theme.inkMuted)
                            }
                            Button {
                                userProtocolStore.remove(id: p.id)
                            } label: {
                                Text("×")
                                    .font(Theme.vt323(12))
                                    .foregroundColor(Theme.inkMuted)
                            }
                            .buttonStyle(.plain)
                        }
                        .padding(.horizontal, Theme.s2)
                        .padding(.vertical, Theme.s2)
                        .frame(maxWidth: .infinity)
                        .background(Theme.bg)
                        .overlay(Rectangle().stroke(Theme.ink, lineWidth: Theme.borderStd))
                    }
                }
            }

            // Add row: input + ADD button
            if showAddProtocol {
                addProtocolForm
            } else {
                HStack(spacing: Theme.s2) {
                    Text("+ add protocol...")
                        .font(Theme.vt323(13))
                        .foregroundColor(Theme.inkMuted)
                        .padding(.horizontal, Theme.s2)
                        .padding(.vertical, 6)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Theme.bg)
                        .overlay(Rectangle().stroke(Theme.ink, lineWidth: Theme.borderStd))
                        .onTapGesture {
                            withAnimation(.easeInOut(duration: 0.15)) { showAddProtocol = true }
                        }

                    Button {
                        withAnimation(.easeInOut(duration: 0.15)) { showAddProtocol = true }
                    } label: {
                        Text("ADD")
                            .font(Theme.vt323(13))
                            .tracking(1.5)
                            .foregroundColor(Theme.ink)
                            .padding(.horizontal, Theme.s4)
                            .padding(.vertical, 6)
                            .background(
                                Rectangle()
                                    .fill(Theme.mint)
                                    .overlay(Rectangle().stroke(Theme.ink, lineWidth: Theme.borderHeavy))
                            )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Theme.s3)
        .background(
            Rectangle()
                .fill(Theme.white)
                .overlay(Rectangle().stroke(Theme.ink, lineWidth: Theme.borderStd))
        )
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
                    .font(Theme.vt323(13))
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
                            .font(Theme.vt323(12))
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
                        .font(Theme.vt323(12))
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
                        .font(Theme.vt323(12))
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
                        .font(Theme.vt323(12))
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
            if let block = cachedBlock {
                VStack(alignment: .leading, spacing: Theme.s2) {
                    // Header row: engraved label on left, dates on right
                    HStack {
                        engravedLabel("ACTIVE BLOCK")
                        Spacer()
                        if !block.dates.isEmpty {
                            Text(block.dates.uppercased())
                                .font(Theme.vt323(12))
                                .tracking(1)
                                .foregroundColor(Theme.ink.opacity(0.65))
                        }
                    }

                    if !block.kpis.isEmpty {
                        VStack(spacing: 5) {
                            ForEach(block.kpis) { kpi in
                                HStack(spacing: 6) {
                                    Text("#\(kpi.number): \(kpi.name)")
                                        .font(Theme.vt323(14))
                                        .foregroundColor(Theme.ink)
                                        .lineLimit(1)
                                        .truncationMode(.tail)
                                        .layoutPriority(1)
                                    Spacer(minLength: 8)
                                    Text(shortKpiCurrent(kpi.current).uppercased())
                                        .font(Theme.vt323(16))
                                        .foregroundColor(kpiStateColor(kpi.current))
                                        .lineLimit(1)
                                        .fixedSize(horizontal: true, vertical: false)
                                }
                                .padding(.bottom, 4)
                                .overlay(
                                    Rectangle()
                                        .frame(height: 1)
                                        .foregroundColor(Theme.ink.opacity(0.25)),
                                    alignment: .bottom
                                )
                            }
                        }
                        .padding(.top, Theme.s2)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(Theme.s3)
                .background(
                    Rectangle()
                        .fill(Theme.white)
                        .overlay(Rectangle().stroke(Theme.ink, lineWidth: Theme.borderStd))
                )
            } else {
                VStack(alignment: .leading, spacing: Theme.s2) {
                    engravedLabel("ACTIVE BLOCK")
                    Text("No active block found in Lil Room Blocks folder.")
                        .font(Theme.vt323(13))
                        .foregroundColor(Theme.inkMuted)
                        .italic()
                        .padding(.vertical, Theme.s2)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(Theme.s3)
                .background(
                    Rectangle()
                        .fill(Theme.white)
                        .overlay(Rectangle().stroke(Theme.ink, lineWidth: Theme.borderStd))
                )
            }
        }
    }

    /// Combines block name + outcome into a banner label. "Block 1" + "Make it real" → "BLOCK 1 · MAKE IT REAL".
    /// Uses middle-dot separator (Stitch convention) and truncates outcome to a single fragment
    /// by cutting at the first colon/hyphen so nested colons don't stack.
    private func blockPillText(_ block: BlockReader.Block) -> String {
        if block.outcome.isEmpty { return block.name }
        var outcome = block.outcome
            .replacingOccurrences(of: "Block outcome:", with: "")
            .replacingOccurrences(of: "outcome:", with: "")
            .trimmingCharacters(in: .whitespaces)
        // Cut outcome at the first colon or en-dash — keeps only the headline fragment.
        for sep in [":", " — ", " – ", " - "] {
            if let r = outcome.range(of: sep) {
                outcome = String(outcome[..<r.lowerBound]).trimmingCharacters(in: .whitespaces)
                break
            }
        }
        let short = outcome.count > 28 ? String(outcome.prefix(28)) + "…" : outcome
        return "\(block.name) · \(short)"
    }

    /// Parses block.dates like "Apr 13 — Apr 19" and returns days left from today.
    /// Returns nil if parsing fails. Accepts em-dash, en-dash, and hyphen separators.
    /// Handles year rollover: if the parsed date is more than 30 days in the past,
    /// retries with currentYear+1 (block ending in January when today is December).
    private func blockDaysLeft(_ dates: String) -> Int? {
        let separators: [String] = [" — ", " – ", " - "]
        var parts: [String] = []
        for sep in separators {
            if dates.contains(sep) {
                parts = dates.components(separatedBy: sep)
                break
            }
        }
        guard parts.count == 2,
              let endStr = parts.last?.trimmingCharacters(in: .whitespaces) else { return nil }

        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        let currentYear = Calendar.current.component(.year, from: Date())
        let todayStart = Calendar.current.startOfDay(for: Date())

        for pattern in ["MMM d yyyy", "MMM d, yyyy", "MMMM d yyyy"] {
            formatter.dateFormat = pattern
            for year in [currentYear, currentYear + 1] {
                guard let end = formatter.date(from: "\(endStr) \(year)") else { continue }
                let days = Calendar.current.dateComponents([.day],
                    from: todayStart,
                    to: Calendar.current.startOfDay(for: end)).day ?? 0
                // If parsing with currentYear landed the block way in the past,
                // it's likely a January block we misread — try currentYear+1.
                if days < -30 && year == currentYear { continue }
                return days
            }
        }
        return nil
    }

    /// Shortens verbose KPI current values like "DONE (SEEDING WEEKEND)" → "DONE".
    /// Keeps just the status keyword; strips parenthetical context.
    private func shortKpiCurrent(_ current: String) -> String {
        let trimmed = current.trimmingCharacters(in: .whitespaces)
        if let parenIndex = trimmed.firstIndex(of: "(") {
            return String(trimmed[..<parenIndex]).trimmingCharacters(in: .whitespaces)
        }
        // Cap at 12 chars for layout sanity
        return trimmed.count > 12 ? String(trimmed.prefix(12)) + "…" : trimmed
    }

    private func kpiStateColor(_ current: String) -> Color {
        let lower = current.lowercased()
        if lower.contains("done") || lower.contains("✅") { return Color(red: 0.15, green: 0.7, blue: 0.3) }
        if lower == "0" { return Color(red: 0.85, green: 0.2, blue: 0.2) }
        return secondaryText
    }

    // MARK: - v2 Kanban cards

    private var kanbanCard: some View {
        let cards = cachedKanban
        return VStack(alignment: .leading, spacing: Theme.s2) {
            engravedLabel("KANBAN QUEUE")

            if cards.isEmpty {
                Text("No in-progress cards in Backlog Kanban.md")
                    .font(Theme.vt323(13))
                    .foregroundColor(Theme.inkMuted)
                    .italic()
                    .padding(.vertical, Theme.s2)
            } else {
                let cap = 4
                VStack(alignment: .leading, spacing: 4) {
                    ForEach(cards.prefix(cap)) { card in
                        HStack(spacing: Theme.s2) {
                            Circle()
                                .fill(columnDotColor(card.column))
                                .frame(width: 8, height: 8)
                            Text(card.title)
                                .font(Theme.vt323(14))
                                .foregroundColor(Theme.ink)
                                .lineLimit(1)
                            Spacer()
                        }
                        .padding(.horizontal, Theme.s2)
                        .padding(.vertical, 4)
                        .background(Theme.bg)
                        .overlay(Rectangle().stroke(Theme.ink, lineWidth: Theme.borderStd))
                    }
                    if cards.count > cap {
                        HStack {
                            Spacer()
                            Text("+ \(cards.count - cap) MORE")
                                .font(Theme.vt323(11))
                                .tracking(1.5)
                                .foregroundColor(Theme.ink.opacity(0.65))
                                .padding(.horizontal, Theme.s2)
                                .padding(.vertical, 2)
                                .overlay(Rectangle().stroke(Theme.ink.opacity(0.5), lineWidth: 1))
                        }
                        .padding(.top, 2)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Theme.s3)
        .background(
            Rectangle()
                .fill(Theme.white)
                .overlay(Rectangle().stroke(Theme.ink, lineWidth: Theme.borderStd))
        )
    }

    private func columnDotColor(_ column: String) -> Color {
        let c = column.lowercased()
        if c.contains("in progress") { return Theme.red }
        if c.contains("block") { return Theme.yellow }
        if c.contains("backlog") { return Theme.mint }
        return Theme.inkMuted
    }

    // MARK: - v2 Leak log card

    private var leakLogCard: some View {
        let total = cachedLeakTotal
        let week = cachedLeakWeek
        return VStack(alignment: .leading, spacing: Theme.s3) {
            engravedLabel("LEAK LOG")

            Text("\(week) this week · \(total) all time. Counter never resets — data, not punishment.")
                .font(Theme.vt323(13))
                .foregroundColor(Theme.ink)
                .fixedSize(horizontal: false, vertical: true)

            Button {
                if let url = URL(string: "file://" + NSHomeDirectory() + "/Documents/LifeOS/02_Logs/Loli%20Sessions/detox-leaks.md") {
                    NSWorkspace.shared.open(url)
                }
            } label: {
                Text("OPEN LOG")
                    .font(Theme.vt323(18))
                    .tracking(2.5)
                    .foregroundColor(Theme.ink)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, Theme.s3)
                    .background(
                        Rectangle()
                            .fill(Theme.mint)
                            .overlay(Rectangle().stroke(Theme.ink, lineWidth: Theme.borderStd))
                    )
            }
            .buttonStyle(.plain)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Theme.s3)
        .background(
            Rectangle()
                .fill(Theme.white)
                .overlay(Rectangle().stroke(Theme.ink, lineWidth: Theme.borderStd))
        )
    }

    // MARK: - v2 Thinking-tax card

    private var thinkingTaxCard: some View {
        let recent = store.weekSessions().filter { $0.completed }
        let totalTax = recent.map(\.thinkingTaxSeconds).reduce(0, +)
        let taxMinutes = totalTax / 60

        return HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 2) {
                engravedLabel("THINKING-TAX")
                Text("\(taxMinutes)m total")
                    .font(Theme.vt323(22))
                    .foregroundColor(Theme.ink)
                    .padding(.top, 2)
            }
            Spacer()
            Text("⏳")
                .font(.system(size: 34))
        }
        .frame(maxWidth: .infinity)
        .padding(Theme.s3)
        .background(
            Rectangle()
                .fill(Theme.bg)
                .overlay(Rectangle().stroke(Theme.ink, lineWidth: Theme.borderStd))
        )
    }

    private var detoxCard: some View {
        VStack(alignment: .leading, spacing: Theme.s2) {
            HStack {
                engravedLabel("DETOX PROTOCOL")
                Spacer()
                if detoxTracker.isActive {
                    Button {
                        detoxTracker.reset()
                    } label: {
                        Text("RESET")
                            .font(Theme.vt323(11))
                            .tracking(1.5)
                            .foregroundColor(Theme.red)
                            .padding(.horizontal, Theme.s2)
                            .padding(.vertical, 2)
                            .background(
                                Rectangle()
                                    .fill(Theme.white)
                                    .overlay(Rectangle().stroke(Theme.red, lineWidth: Theme.borderStd))
                            )
                    }
                    .buttonStyle(.plain)
                }
            }

            if let day = detoxTracker.currentDay {
                if detoxTracker.isInSustained, let susDay = detoxTracker.sustainedDay {
                    Text("SUS/\(susDay)")
                        .font(Theme.vt323(32))
                        .foregroundColor(Theme.ink)
                        .frame(maxWidth: .infinity, alignment: .center)
                } else {
                    Text("\(String(format: "%02d", day))/21")
                        .font(Theme.vt323(32))
                        .foregroundColor(Theme.ink)
                        .frame(maxWidth: .infinity, alignment: .center)
                }

                if let phase = detoxTracker.phase {
                    HStack {
                        Spacer()
                        Text("PHASE \(phaseNumber(day: day)): \(phase.rawValue.uppercased())")
                            .font(Theme.vt323(13))
                            .tracking(1.5)
                            .foregroundColor(Theme.ink)
                            .padding(.horizontal, Theme.s3)
                            .padding(.vertical, 3)
                            .background(
                                Rectangle()
                                    .fill(Theme.mint)
                                    .overlay(Rectangle().stroke(Theme.ink, lineWidth: Theme.borderStd))
                            )
                        Spacer()
                    }
                }

                detoxLEDStrip(day: day)
                    .padding(.top, 4)
            } else {
                Button {
                    detoxTracker.start()
                } label: {
                    Text("START 21-DAY")
                        .font(Theme.vt323(13))
                        .tracking(1.5)
                        .foregroundColor(Theme.ink)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, Theme.s2)
                        .background(
                            Rectangle()
                                .fill(Theme.yellow)
                                .overlay(Rectangle().stroke(Theme.ink, lineWidth: Theme.borderHeavy))
                        )
                }
                .buttonStyle(.plain)
                .padding(.top, 4)

                Text("21 days. No resets on leaks — counter keeps climbing.")
                    .font(Theme.vt323(12))
                    .foregroundColor(Theme.inkMuted)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, 4)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Theme.s3)
        .background(
            Rectangle()
                .fill(Theme.white)
                .overlay(Rectangle().stroke(Theme.ink, lineWidth: Theme.borderStd))
        )
    }

    /// Long 21-cell LED strip — light container (cream) with phase-colored cells.
    /// Each cell has a 1px ink outline so empty cells read as "slots" and lit cells
    /// read as "filled slots". Matches the brutalist card palette of surrounding cards.
    private func detoxLEDStrip(day: Int) -> some View {
        HStack(spacing: 3) {
            ForEach(1...21, id: \.self) { i in
                Rectangle()
                    .fill(i <= day ? ledColor(for: i) : Theme.surfaceContainer)
                    .overlay(Rectangle().stroke(Theme.ink, lineWidth: 1))
                    .frame(width: 10, height: 20)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, Theme.s2)
        .padding(.vertical, Theme.s2)
        .background(
            Rectangle()
                .fill(Theme.bg)
                .overlay(Rectangle().stroke(Theme.ink, lineWidth: Theme.borderStd))
        )
    }

    private func ledColor(for day: Int) -> Color {
        switch day {
        case 1...3: return Theme.red
        case 4...7: return Theme.orange
        case 8...14: return Theme.yellow
        case 15...21: return Theme.mint
        default: return Theme.phaseSustained
        }
    }

    /// Phase 1-4 for day 1-21. Day > 21 means the user is in sustained phase —
    /// clamp to phase 4 (CONSOLIDATE) since the 21-day protocol has ended.
    /// The sustained day count is shown separately via `detoxTracker.sustainedDay`.
    private func phaseNumber(day: Int) -> Int {
        switch day {
        case ..<4: return 1          // 1-3: withdrawal
        case 4...7: return 2         // 4-7: restabilize
        case 8...14: return 3        // 8-14: recalibrate
        default: return 4            // 15+ (incl. sustained): consolidate
        }
    }

    private var kRatesCard: some View {
        let weekKQualifying = store.weekSessions()
            .filter { $0.completed && $0.countsTowardK && $0.kIdentity != nil }
        let counts: [Identity: Int] = Dictionary(
            grouping: weekKQualifying,
            by: { Identity(rawValue: $0.kIdentity!) ?? .builder }
        ).mapValues { $0.count }

        // Prior week for trend delta — explicit date window [-14, -7) days from today start.
        // Using startTime >= priorStart && startTime < priorEnd avoids the dateComponents
        // overflow around week/month boundaries and compares apples-to-apples with this-week.
        let cal = Calendar.current
        let todayStart = cal.startOfDay(for: Date())
        let priorStart = cal.date(byAdding: .day, value: -14, to: todayStart) ?? todayStart
        let priorEnd = cal.date(byAdding: .day, value: -7, to: todayStart) ?? todayStart
        let priorKQ = store.sessions.filter {
            $0.completed && $0.countsTowardK && $0.kIdentity != nil &&
            $0.startTime >= priorStart && $0.startTime < priorEnd
        }
        let priorCounts: [Identity: Int] = Dictionary(
            grouping: priorKQ,
            by: { Identity(rawValue: $0.kIdentity!) ?? .builder }
        ).mapValues { $0.count }

        return VStack(alignment: .leading, spacing: Theme.s3) {
            engravedLabel("K IDENTITY RATES")

            VStack(spacing: Theme.s2) {
                ForEach(Identity.allCases, id: \.self) { identity in
                    let count = counts[identity] ?? 0
                    let prior = priorCounts[identity] ?? 0
                    let delta = count - prior
                    HStack(spacing: Theme.s3) {
                        Text(identity.displayName.uppercased())
                            .font(Theme.vt323(13))
                            .tracking(1)
                            .foregroundColor(count == 0 ? Theme.red : Theme.ink)
                            .frame(width: 84)
                            .padding(.vertical, 4)
                            .background(Theme.bg)
                            .overlay(Rectangle().stroke(Theme.ink, lineWidth: Theme.borderStd))

                        // Bar — capped to leave room for stats on the right
                        GeometryReader { geo in
                            let pct = min(1.0, Double(count) / 7.0)
                            ZStack(alignment: .leading) {
                                // Track — red tint for dormant so the "empty" state reads visually
                                Rectangle()
                                    .fill(count == 0 ? Theme.red.opacity(0.12) : Theme.surfaceContainer)
                                    .overlay(Rectangle().stroke(Theme.ink, lineWidth: Theme.borderStd))
                                Rectangle()
                                    .fill(kBarColor(count: count))
                                    .frame(width: geo.size.width * pct)
                            }
                            .frame(height: 20)
                        }
                        .frame(maxWidth: .infinity)
                        .frame(height: 20)
                        .layoutPriority(1)

                        Text("\(count)/7")
                            .font(Theme.vt323(14))
                            .foregroundColor(count == 0 ? Theme.red : Theme.ink)
                            .frame(width: 42, alignment: .trailing)

                        HStack(spacing: 4) {
                            Text(kStatusLabel(count: count))
                                .font(Theme.vt323(12))
                                .tracking(1.5)
                            Text(trendIcon(delta: delta))
                                .font(Theme.vt323(12))
                        }
                        .foregroundColor(kStatusColor(count: count))
                        .frame(width: 128, alignment: .trailing)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Theme.s3)
        .background(
            Rectangle()
                .fill(Theme.white)
                .overlay(Rectangle().stroke(Theme.ink, lineWidth: Theme.borderStd))
        )
    }

    private func kBarColor(count: Int) -> Color {
        if count == 0 { return Theme.red }
        if count <= 2 { return Theme.yellow }
        return Theme.mint
    }

    private func kStatusColor(count: Int) -> Color {
        if count == 0 { return Theme.red }
        if count <= 2 { return Color(red: 0.7, green: 0.5, blue: 0.0) }
        return Color(red: 0.0, green: 0.43, blue: 0.13)
    }

    private func kStatusLabel(count: Int) -> String {
        if count == 0 { return "DORMANT" }
        if count <= 2 { return "SLIPPING" }
        return "HOLDING"
    }

    private func trendIcon(delta: Int) -> String {
        if delta > 0 { return "[▲ +\(delta)]" }
        if delta < 0 { return "[▼ \(delta)]" }
        return "[▬]"
    }

    private var ventureCard: some View {
        let weekSessions = store.weekSessions().filter { $0.completed && $0.venture != nil }
        let byVenture = Dictionary(grouping: weekSessions, by: { $0.venture! })
            .mapValues { $0.map(\.totalDurationSeconds).reduce(0, +) / 60 }
        let totalMin = byVenture.values.reduce(0, +)

        return VStack(alignment: .leading, spacing: Theme.s2) {
            engravedLabel("VENTURE DISTRIBUTION")

            if byVenture.isEmpty {
                Text("No tagged sessions this week.")
                    .font(Theme.vt323(13))
                    .foregroundColor(Theme.inkMuted)
                    .italic()
                    .padding(.vertical, Theme.s2)
            } else {
                VStack(spacing: 4) {
                    ForEach(Array(byVenture.sorted { $0.value > $1.value }.enumerated()), id: \.offset) { idx, pair in
                        let (key, min) = pair
                        let pct = totalMin > 0 ? Int(Double(min) / Double(totalMin) * 100) : 0
                        let v = Venture(rawValue: key)
                        HStack(spacing: Theme.s2) {
                            Text(v?.displayName ?? key)
                                .font(Theme.vt323(12))
                                .foregroundColor(Theme.ink)
                                .frame(width: 64, alignment: .trailing)
                            GeometryReader { geo in
                                ZStack(alignment: .leading) {
                                    Rectangle()
                                        .fill(Theme.surfaceContainer)
                                        .overlay(Rectangle().stroke(Theme.ink, lineWidth: Theme.borderStd))
                                    Rectangle()
                                        .fill(ventureBarColor(idx))
                                        .frame(width: geo.size.width * (Double(min) / Double(max(1, totalMin))))
                                }
                                .frame(height: 12)
                            }
                            .frame(height: 12)
                            Text("\(pct)%")
                                .font(Theme.vt323(12))
                                .foregroundColor(Theme.ink)
                                .frame(width: 36, alignment: .trailing)
                        }
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Theme.s3)
        .background(
            Rectangle()
                .fill(Theme.white)
                .overlay(Rectangle().stroke(Theme.ink, lineWidth: Theme.borderStd))
        )
    }

    private func ventureBarColor(_ index: Int) -> Color {
        switch index {
        case 0: return Theme.mint
        case 1: return Theme.yellow
        case 2: return Theme.pink
        default: return Theme.surfaceVariant
        }
    }

    private var trailsCard: some View {
        let weekKQ = store.weekSessions().filter { $0.completed && $0.countsTowardK && $0.trail != nil }
        let trailCount = Dictionary(grouping: weekKQ, by: { $0.trail! }).mapValues { $0.count }

        return VStack(alignment: .leading, spacing: Theme.s2) {
            engravedLabel("TRAILS WALKED")

            if trailCount.isEmpty {
                Text("No trails walked this week.")
                    .font(Theme.vt323(13))
                    .foregroundColor(Theme.inkMuted)
                    .italic()
                    .padding(.vertical, Theme.s2)
            } else {
                VStack(spacing: 4) {
                    ForEach(trailCount.sorted { $0.value > $1.value }, id: \.key) { (key, count) in
                        let t = Trail(rawValue: key)
                        HStack {
                            Text("\(t?.identity.emoji ?? "·") \(t?.displayName ?? key)")
                                .font(Theme.vt323(13))
                                .foregroundColor(Theme.ink)
                            Spacer()
                            Text("\(count) step\(count == 1 ? "" : "s")")
                                .font(Theme.vt323(12))
                                .foregroundColor(Theme.inkMuted)
                        }
                        .padding(.vertical, 2)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Theme.s3)
        .background(
            Rectangle()
                .fill(Theme.white)
                .overlay(Rectangle().stroke(Theme.ink, lineWidth: Theme.borderStd))
        )
    }

    private var reportCard: some View {
        VStack(alignment: .leading, spacing: Theme.s3) {
            engravedLabel("WEEKLY REPORT")

            Button {
                if let url = WeeklyReportGenerator.generate(from: store) {
                    lastReportPath = url.path
                } else {
                    lastReportPath = "— no completed sessions this week —"
                }
            } label: {
                Text("GENERATE")
                    .font(Theme.vt323(18))
                    .tracking(2.5)
                    .foregroundColor(Theme.ink)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, Theme.s3)
                    .background(
                        Rectangle()
                            .fill(Theme.mint)
                            .overlay(Rectangle().stroke(Theme.ink, lineWidth: Theme.borderStd))
                    )
            }
            .buttonStyle(.plain)

            if let path = lastReportPath {
                Text(path)
                    .font(Theme.vt323(11))
                    .foregroundColor(Theme.inkMuted)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Theme.s3)
        .background(
            Rectangle()
                .fill(Theme.white)
                .overlay(Rectangle().stroke(Theme.ink, lineWidth: Theme.borderStd))
        )
    }

    // MARK: - Glass Components

    private func glassChartCard<Content: View>(title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title)
                .font(Theme.vt323(16))
                .foregroundColor(secondaryText)
                .tracking(1)
            content()
        }
        .surfaceCard()
    }

    private func glassStatCard(_ title: String, value: String, color: Color, active: Bool = false) -> some View {
        VStack(spacing: 4) {
            Text(title.uppercased())
                .font(Theme.vt323(11))
                .tracking(1)
                .foregroundColor(Theme.inkMuted)
            Text(value)
                .font(Theme.vt323(26))
                .foregroundColor(color)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, Theme.s3)
        .padding(.horizontal, Theme.s2)
        .background(
            Rectangle()
                .fill(active ? Theme.mint : Theme.surfaceContainer)
                .overlay(Rectangle().stroke(Theme.ink, lineWidth: Theme.borderStd))
        )
    }

    /// Legacy inline section header used within tab content (no underline).
    private func sectionHeader(_ text: String) -> some View {
        Text(text.uppercased())
            .font(Theme.vt323(14))
            .foregroundColor(Theme.inkMuted)
            .tracking(1.5)
            .padding(.top, Theme.s2)
    }

    /// Stitch-style section title bar with heavy border underline + optional trailing chip.
    @ViewBuilder
    private func sectionTitleBar(
        _ text: String,
        titleColor: Color = Theme.ink,
        trailing: (() -> AnyView)? = nil
    ) -> some View {
        HStack(alignment: .center) {
            Text(text.uppercased())
                .font(Theme.vt323(22))
                .tracking(2)
                .foregroundColor(titleColor)
            Spacer()
            if let trailing = trailing {
                trailing()
            }
        }
        .padding(.bottom, 6)
        .overlay(
            Rectangle()
                .frame(height: Theme.borderHeavy)
                .foregroundColor(Theme.ink),
            alignment: .bottom
        )
    }

    /// Engraved label — small nested caps-tag used inside cards for metadata.
    private func engravedLabel(_ text: String, bg: Color = Theme.bg) -> some View {
        Text(text.uppercased())
            .font(Theme.vt323(12))
            .tracking(1.5)
            .foregroundColor(Theme.ink.opacity(0.7))
            .padding(.horizontal, Theme.s2)
            .padding(.vertical, 3)
            .background(bg)
            .overlay(Rectangle().stroke(Theme.ink, lineWidth: Theme.borderStd))
    }

    private func emptyState(_ text: String) -> some View {
        Text(text)
            .font(Theme.vt323(16))
            .foregroundColor(tertiaryText)
            .frame(maxWidth: .infinity, alignment: .center)
            .padding(.vertical, 40)
            .surfaceCard()
    }

    private func legendDot(color: Color, label: String) -> some View {
        HStack(spacing: 6) {
            Circle()
                .fill(color)
                .frame(width: 8, height: 8)
            Text(label)
                .font(Theme.vt323(13))
                .foregroundColor(secondaryText)
        }
    }

    // MARK: - Row Components

    private func sessionRow(_ session: FocusSession) -> some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 3) {
                Text(session.name)
                    .font(Theme.vt323(18))
                    .foregroundColor(primaryText)
                Text(session.startTime, style: .time)
                    .font(Theme.vt323(13))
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
                    .font(Theme.vt323(18))
                    .foregroundColor(secondaryText)
                HStack(spacing: 8) {
                    Text("\(session.distractionCount) dist.")
                        .font(Theme.vt323(13))
                        .foregroundColor(tertiaryText)
                    Text("\(Int(session.focusScore))%")
                        .font(Theme.vt323(14))
                        .foregroundColor(scoreColor(session.focusScore))
                }
            }
        }
        .surfaceCard(padding: 10)
    }

    private func appDistractionRow(rank: Int, app: String, count: Int, seconds: Int) -> some View {
        HStack {
            Text("#\(rank)")
                .font(Theme.vt323(16))
                .foregroundColor(tertiaryText)
                .frame(width: 30)
            Text(app)
                .font(Theme.vt323(18))
                .foregroundColor(primaryText)
            Spacer()
            Text("\(count) switches")
                .font(Theme.vt323(14))
                .foregroundColor(Theme.orange)
            Text("~\(seconds / 60)m lost")
                .font(Theme.vt323(14))
                .foregroundColor(Theme.red)
        }
        .surfaceCard(padding: 10)
    }

    private func distractionRow(_ record: DistractionRecord) -> some View {
        HStack {
            Image(systemName: record.type == .appSwitch ? "arrow.left.arrow.right" : "eye.slash")
                .font(.system(size: 11))
                .foregroundColor(tertiaryText)
            Text(record.type == .appSwitch ? "Switched to \(record.toApp)" : "Looked away")
                .font(Theme.vt323(15))
                .foregroundColor(secondaryText)
            Spacer()
            Text(record.timestamp, style: .time)
                .font(Theme.vt323(13))
                .foregroundColor(tertiaryText)
            if record.durationSeconds > 0 {
                Text("\(record.durationSeconds)s")
                    .font(Theme.vt323(13))
                    .foregroundColor(Theme.red.opacity(0.7))
            }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 5)
    }

    private func tipCard(_ tip: FocusTip) -> some View {
        VStack(alignment: .leading, spacing: Theme.s2) {
            HStack {
                Text(tip.category.rawValue.uppercased())
                    .font(Theme.vt323(11))
                    .tracking(1.5)
                    .foregroundColor(categoryTextColor(tip.category))
                    .padding(.horizontal, Theme.s2)
                    .padding(.vertical, 2)
                    .background(categoryBgColor(tip.category))
                    .overlay(Rectangle().stroke(Theme.ink, lineWidth: Theme.borderStd))
                Spacer()
            }
            Text(tip.title)
                .font(Theme.vt323(18))
                .foregroundColor(Theme.ink)
                .fixedSize(horizontal: false, vertical: true)
            Text(tip.description)
                .font(Theme.vt323(13))
                .foregroundColor(Theme.inkMuted)
                .fixedSize(horizontal: false, vertical: true)
                .lineSpacing(2)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Theme.s3)
        .background(
            Rectangle()
                .fill(Theme.bg)
                .overlay(Rectangle().stroke(Theme.ink, lineWidth: Theme.borderStd))
        )
    }

    // MARK: - Helpers

    private func scoreColor(_ score: Double) -> Color {
        if score >= 80 { return Color(red: 0.15, green: 0.7, blue: 0.3) }
        if score >= 60 { return Color(red: 0.8, green: 0.65, blue: 0.0) }
        return Color(red: 0.85, green: 0.2, blue: 0.2)
    }

    // Stitch category pill colors — solid bg + ink border.
    private func categoryBgColor(_ cat: FocusTip.Category) -> Color {
        switch cat {
        case .pattern: return Theme.mintSoft
        case .technique: return Color(red: 0.0, green: 0.43, blue: 0.13)   // #006E21 dark green
        case .environment: return Theme.yellow
        case .mindset: return Theme.pink
        }
    }

    private func categoryTextColor(_ cat: FocusTip.Category) -> Color {
        cat == .technique ? .white : Theme.ink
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
