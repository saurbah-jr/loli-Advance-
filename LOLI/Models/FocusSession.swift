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

    // v2 — Life OS structured tags (optional for backward compat with legacy sessions)
    var venture: String?          // "lil-room", "sober", "polymarket", etc.
    var trail: String?            // "15k-monthly-retainers", "70kg", etc.
    var xCapability: String?      // "writing-muscle", "endurance-capacity"
    var kIdentity: String?        // "builder", "athlete", "creator"
    var protocols: [String]       // ["q2-85-day", "block-1", "dopamine-detox"]
    var outputExists: Bool?       // binary — did Y produce an artifact? (prompted at session end)
    var kpiAffected: String?      // "block-1-#2" — which block KPI this session moved
    var whyZ: String?             // explicit "why this matters" (Z field) — optional free text
    var thinkingTaxSeconds: Int   // time between popover open and session start (choosing tax)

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

    /// True when session crossed the minimum duration to count toward K identity rate.
    /// Locked at 25 min per Loli v2 spec (see 10_Outputs/loli-v2-feature-spec-2026-04-18.md).
    var countsTowardK: Bool {
        totalDurationSeconds >= 25 * 60
    }

    init(
        name: String,
        venture: String? = nil,
        trail: String? = nil,
        xCapability: String? = nil,
        kIdentity: String? = nil,
        protocols: [String] = [],
        kpiAffected: String? = nil,
        whyZ: String? = nil,
        thinkingTaxSeconds: Int = 0
    ) {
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
        self.venture = venture
        self.trail = trail
        self.xCapability = xCapability
        self.kIdentity = kIdentity
        self.protocols = protocols
        self.outputExists = nil
        self.kpiAffected = kpiAffected
        self.whyZ = whyZ
        self.thinkingTaxSeconds = thinkingTaxSeconds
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
