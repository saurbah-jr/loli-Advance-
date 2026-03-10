import Foundation

struct FocusTip: Identifiable {
    let id = UUID()
    let title: String
    let description: String
    let category: Category

    enum Category: String {
        case pattern = "PATTERN"
        case technique = "TECHNIQUE"
        case environment = "ENVIRONMENT"
        case mindset = "MINDSET"
    }
}

@MainActor
class FocusHacksEngine {

    static func generateTips(from store: SessionStore) -> [FocusTip] {
        var tips: [FocusTip] = []

        // Pattern-based tips from user data
        let topApps = store.topDistractingApps(days: 7)
        if let worst = topApps.first {
            let mins = worst.totalSeconds / 60
            tips.append(FocusTip(
                title: "Your #1 Distraction: \(worst.app)",
                description: "You switched to \(worst.app) \(worst.count) times this week, losing ~\(mins) minutes. Try quitting it before focus sessions.",
                category: .pattern
            ))
        }

        let avgScore = store.averageFocusScore(days: 7)
        if avgScore > 0 && avgScore < 70 {
            tips.append(FocusTip(
                title: "Focus Score Below 70%",
                description: "Your average focus score is \(Int(avgScore))%. Try shorter 15-minute sessions to build the habit before going longer.",
                category: .technique
            ))
        } else if avgScore >= 85 {
            tips.append(FocusTip(
                title: "Great Focus This Week!",
                description: "Your average focus score is \(Int(avgScore))%. You're in the zone - try extending sessions by 5-10 minutes.",
                category: .pattern
            ))
        }

        let todaySessions = store.todaySessions()
        let totalResets = todaySessions.map(\.timerResetCount).reduce(0, +)
        if totalResets > 3 {
            tips.append(FocusTip(
                title: "Too Many Timer Resets Today",
                description: "Your timer reset \(totalResets) times today. Try the 2-minute rule: when tempted to switch, wait 2 minutes. The urge usually passes.",
                category: .mindset
            ))
        }

        // Check if distractions spike at certain hours
        let recentSessions = store.weekSessions()
        var hourCounts: [Int: Int] = [:]
        for session in recentSessions {
            for distraction in session.distractions {
                let hour = Calendar.current.component(.hour, from: distraction.timestamp)
                hourCounts[hour, default: 0] += 1
            }
        }
        if let peakHour = hourCounts.max(by: { $0.value < $1.value }), peakHour.value > 5 {
            let hourStr = String(format: "%d:00", peakHour.key)
            tips.append(FocusTip(
                title: "Peak Distraction Hour: \(hourStr)",
                description: "You get distracted most around \(hourStr). Schedule less demanding tasks at that time, or take a break.",
                category: .pattern
            ))
        }

        // General tips (always include a few)
        tips.append(contentsOf: generalTips())

        return tips
    }

    private static func generalTips() -> [FocusTip] {
        let all: [FocusTip] = [
            FocusTip(
                title: "The 5-Second Rule",
                description: "When you feel the urge to switch apps, count to 5. If the urge passes, you just saved yourself 10+ minutes of distraction.",
                category: .technique
            ),
            FocusTip(
                title: "Close All Tabs First",
                description: "Before starting a focus session, close every tab and app you won't need. Reduce temptation to zero.",
                category: .environment
            ),
            FocusTip(
                title: "Name Your Intention",
                description: "Sessions with specific names like 'Write intro paragraph' keep you focused better than vague ones like 'Work'.",
                category: .mindset
            ),
            FocusTip(
                title: "The Pomodoro Sweet Spot",
                description: "25-minute sessions with 5-minute breaks are proven to maintain focus. Don't fight your attention span, work with it.",
                category: .technique
            ),
            FocusTip(
                title: "Put Your Phone in Another Room",
                description: "Even a silenced phone on your desk reduces cognitive capacity by ~10%. Out of sight = out of mind.",
                category: .environment
            ),
            FocusTip(
                title: "Drink Water, Not Coffee",
                description: "Dehydration drops focus by 25%. Keep a water bottle visible. Coffee helps initially but causes crashes.",
                category: .environment
            ),
            FocusTip(
                title: "The 2-Minute Capture",
                description: "If a random thought pops up, write it down in 2 seconds and return to work. Don't follow the thought rabbit hole.",
                category: .mindset
            ),
        ]
        // Return 2 random general tips
        return Array(all.shuffled().prefix(2))
    }
}
