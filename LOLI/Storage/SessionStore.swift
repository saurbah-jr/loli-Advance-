import Foundation

@MainActor
class SessionStore: ObservableObject {
    @Published var sessions: [FocusSession] = []

    private let fileURL: URL

    init() {
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        let loliDir = appSupport.appendingPathComponent("LOLI", isDirectory: true)
        try? FileManager.default.createDirectory(at: loliDir, withIntermediateDirectories: true)
        self.fileURL = loliDir.appendingPathComponent("sessions.json")
        load()
    }

    func save(_ session: FocusSession) {
        if let index = sessions.firstIndex(where: { $0.id == session.id }) {
            sessions[index] = session
        } else {
            sessions.insert(session, at: 0)
        }
        persist()
    }

    func todaySessions() -> [FocusSession] {
        let calendar = Calendar.current
        return sessions.filter { calendar.isDateInToday($0.startTime) }
    }

    func weekSessions() -> [FocusSession] {
        let calendar = Calendar.current
        let weekAgo = calendar.date(byAdding: .day, value: -7, to: Date())!
        return sessions.filter { $0.startTime >= weekAgo }
    }

    func topDistractingApps(days: Int = 7) -> [(app: String, count: Int, totalSeconds: Int)] {
        let cutoff = Calendar.current.date(byAdding: .day, value: -days, to: Date())!
        let recentSessions = sessions.filter { $0.startTime >= cutoff }

        var appStats: [String: (count: Int, seconds: Int)] = [:]
        for session in recentSessions {
            for distraction in session.distractions where distraction.type == .appSwitch {
                let existing = appStats[distraction.toApp] ?? (0, 0)
                appStats[distraction.toApp] = (existing.count + 1, existing.seconds + distraction.durationSeconds)
            }
        }

        return appStats.map { (app: $0.key, count: $0.value.count, totalSeconds: $0.value.seconds) }
            .sorted { $0.count > $1.count }
    }

    func averageFocusScore(days: Int = 7) -> Double {
        let cutoff = Calendar.current.date(byAdding: .day, value: -days, to: Date())!
        let recent = sessions.filter { $0.startTime >= cutoff && $0.totalDurationSeconds > 0 }
        guard !recent.isEmpty else { return 0 }
        return recent.map(\.focusScore).reduce(0, +) / Double(recent.count)
    }

    func totalFocusedMinutes(days: Int = 7) -> Int {
        let cutoff = Calendar.current.date(byAdding: .day, value: -days, to: Date())!
        let recent = sessions.filter { $0.startTime >= cutoff }
        return recent.map(\.focusedSeconds).reduce(0, +) / 60
    }

    // MARK: - Persistence

    private func load() {
        guard FileManager.default.fileExists(atPath: fileURL.path) else { return }
        do {
            let data = try Data(contentsOf: fileURL)
            sessions = try JSONDecoder().decode([FocusSession].self, from: data)
        } catch {
            print("SessionStore load error: \(error)")
        }
    }

    private func persist() {
        do {
            let data = try JSONEncoder().encode(sessions)
            try data.write(to: fileURL, options: .atomic)
        } catch {
            print("SessionStore save error: \(error)")
        }
    }
}
