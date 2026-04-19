import SwiftUI

enum Mood: Int {
    case normal = 0
    case tired = 1
    case angry = 2
    case happy = 3
    case frozen = 4
    case scary = 5
    case curious = 6
}

/// Detox phase → mood mapping per Loli v2 spec.
/// Reuses existing mood sprites until dedicated detox sprites exist.
/// Phase boundaries match the 21-day detox arc (withdrawal → restabilize → recalibration → consolidation → sustained).
extension Mood {
    enum DetoxPhase: String {
        case withdrawal      // days 1-3 — droopy eyes
        case restabilize     // days 4-7 — half-open
        case recalibration   // days 8-14 — alert
        case consolidation   // days 15-21 — sharp
        case sustained       // day 22+ — earned
    }

    static func forDetoxDay(_ day: Int) -> Mood {
        switch day {
        case 1...3:   return .tired      // withdrawal → droopy
        case 4...7:   return .frozen     // restabilize → half-open
        case 8...14:  return .curious    // recalibration → alert
        case 15...21: return .happy      // consolidation → sharp
        default:      return .normal     // sustained (22+) or unknown
        }
    }

    static func detoxPhase(for day: Int) -> DetoxPhase {
        switch day {
        case 1...3:   return .withdrawal
        case 4...7:   return .restabilize
        case 8...14:  return .recalibration
        case 15...21: return .consolidation
        default:      return .sustained
        }
    }

    /// Phase-aware opening message per Loli v2 spec.
    static func detoxOpeningMessage(for day: Int) -> String {
        switch detoxPhase(for: day) {
        case .withdrawal:
            return "this is the hardest stretch. don't trust your brain right now."
        case .restabilize:
            return "your baseline is shifting. notice boredom as data, not signal."
        case .recalibration:
            return "serotonin coming back online. patience is the marker."
        case .consolidation:
            return "you're building a floor, not testing willpower."
        case .sustained:
            return "the floor exists. now you stand on it."
        }
    }
}
