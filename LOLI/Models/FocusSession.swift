import Foundation

struct FocusSession: Codable, Identifiable {
    let id: UUID
    var name: String
    let startTime: Date
    var endTime: Date?
    var totalDurationSeconds: Int
    var focusedSeconds: Int
    var distractionCount: Int
    var timerResetCount: Int
    var distractions: [DistractionRecord]
    var completed: Bool

    var distractedSeconds: Int {
        totalDurationSeconds - focusedSeconds
    }

    var focusScore: Double {
        guard totalDurationSeconds > 0 else { return 100 }
        return (Double(focusedSeconds) / Double(totalDurationSeconds)) * 100
    }

    var formattedDuration: String {
        let mins = totalDurationSeconds / 60
        let secs = totalDurationSeconds % 60
        return String(format: "%02d:%02d", mins, secs)
    }

    init(name: String) {
        self.id = UUID()
        self.name = name.isEmpty ? "Untitled Session" : name
        self.startTime = Date()
        self.endTime = nil
        self.totalDurationSeconds = 0
        self.focusedSeconds = 0
        self.distractionCount = 0
        self.timerResetCount = 0
        self.distractions = []
        self.completed = false
    }
}

struct DistractionRecord: Codable, Identifiable {
    let id: UUID
    let timestamp: Date
    let fromApp: String
    let toApp: String
    var durationSeconds: Int
    let type: DistractionType

    enum DistractionType: String, Codable {
        case appSwitch
        case lookAway
    }

    init(fromApp: String, toApp: String, type: DistractionType) {
        self.id = UUID()
        self.timestamp = Date()
        self.fromApp = fromApp
        self.toApp = toApp
        self.durationSeconds = 0
        self.type = type
    }
}
