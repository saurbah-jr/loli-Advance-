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

        // MARK: - v2 Life OS tips (venture / trail / K identity signals)

        let todayAll = store.todaySessions().filter { $0.completed }

        // Sessions under 25 min — don't count toward K
        let subKSessions = todayAll.filter { !$0.countsTowardK }
        if subKSessions.count >= 2 {
            tips.append(FocusTip(
                title: "Sessions Below 25-min K Threshold",
                description: "\(subKSessions.count) sessions today ran under 25 min. Logged but don't count toward your K identity rate. Batch into longer blocks.",
                category: .pattern
            ))
        }

        // Untagged sessions — no venture set
        let untagged = todayAll.filter { $0.venture == nil }
        if !untagged.isEmpty {
            let noun = untagged.count == 1 ? "session" : "sessions"
            tips.append(FocusTip(
                title: "Untagged Sessions Today",
                description: "\(untagged.count) \(noun) without a venture tag. Set venture + trail at start so data feeds your ledger.",
                category: .mindset
            ))
        }

        // Single-venture day — >80% on one venture
        let tagged = todayAll.filter { $0.venture != nil }
        if tagged.count >= 3 {
            let counts = Dictionary(grouping: tagged, by: { $0.venture! }).mapValues { $0.count }
            if let top = counts.max(by: { $0.value < $1.value }),
               Double(top.value) / Double(tagged.count) > 0.8 {
                tips.append(FocusTip(
                    title: "Single-Venture Day: \(top.key)",
                    description: "\(Int(Double(top.value)/Double(tagged.count) * 100))% of today's tagged sessions were on \(top.key). Cross-venture ledger flags imbalance. Intentional or drift?",
                    category: .pattern
                ))
            }
        }

        // v2 — high thinking-tax (time spent choosing what to do)
        let recentCompleted = store.weekSessions().filter { $0.completed }
        let highTaxSessions = recentCompleted.filter { $0.thinkingTaxSeconds > 90 }
        if highTaxSessions.count >= 3 {
            let avgTax = highTaxSessions.map(\.thinkingTaxSeconds).reduce(0, +) / max(1, highTaxSessions.count)
            tips.append(FocusTip(
                title: "High Thinking-Tax",
                description: "\(highTaxSessions.count) sessions this week took >90s to start (avg \(avgTax)s choosing). Character rule 2: thinking ≠ execution. Set up Y faster or start ugly.",
                category: .mindset
            ))
        }

        // v2 — leak streak from LeakLog
        let recentLeaks = LeakLog.countRecent(days: 3)
        if recentLeaks >= 3 {
            tips.append(FocusTip(
                title: "Leak Pattern — 3-Day",
                description: "\(recentLeaks) leaks logged in the last 3 days. Counter isn't resetting (good) — but frequency is rising. Check high-risk windows.",
                category: .pattern
            ))
        }

        // v2 — "you've done this before" (re-derivation check)
        let sessionCounts = Dictionary(grouping: store.sessions.filter { $0.completed && !$0.name.isEmpty }, by: { $0.name.lowercased() })
            .mapValues { $0.count }
        if let repeated = sessionCounts.max(by: { $0.value < $1.value }), repeated.value >= 3 {
            tips.append(FocusTip(
                title: "Repeated Y: \(repeated.key.prefix(40))",
                description: "This session name has appeared \(repeated.value) times in your history. Re-derivation check — is the past work retrievable or are you starting over?",
                category: .pattern
            ))
        }

        // K identity distribution (last 7 days)
        let weekTagged = store.weekSessions().filter { $0.completed && $0.kIdentity != nil && $0.countsTowardK }
        if weekTagged.count >= 5 {
            let identityCounts = Dictionary(grouping: weekTagged, by: { $0.kIdentity! }).mapValues { $0.count }
            let dormantIdentities = Identity.allCases
                .filter { identityCounts[$0.rawValue] ?? 0 == 0 }
            if !dormantIdentities.isEmpty {
                let names = dormantIdentities.map { "\($0.emoji) \($0.displayName.lowercased())" }.joined(separator: ", ")
                tips.append(FocusTip(
                    title: "Dormant Identity This Week",
                    description: "Zero K-qualifying sessions for \(names) in the last 7 days. Identity lag signal — re-budget or drop the claim.",
                    category: .pattern
                ))
            }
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
