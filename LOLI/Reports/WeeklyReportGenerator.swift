import Foundation

/// Generates a weekly markdown report and writes to Life OS vault.
/// Path: ~/Documents/LifeOS/02_Logs/Loli Sessions/Weekly/YYYY-WW.md
/// Format: summary table top, narrative below (per feedback_debrief_format.md).
@MainActor
enum WeeklyReportGenerator {
    private static let vaultSubpath = "Documents/LifeOS/02_Logs/Loli Sessions/Weekly"

    @discardableResult
    static func generate(from store: SessionStore) -> URL? {
        let week = store.weekSessions().filter { $0.completed }
        guard !week.isEmpty else { return nil }

        let home = FileManager.default.homeDirectoryForCurrentUser
        let folder = home.appendingPathComponent(vaultSubpath, isDirectory: true)
        do {
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        } catch {
            print("WeeklyReport: folder create failed — \(error)")
            return nil
        }

        let now = Date()
        let yearWeekFormatter = DateFormatter()
        yearWeekFormatter.dateFormat = "yyyy-'W'ww"
        let fileName = "\(yearWeekFormatter.string(from: now)).md"
        let fileURL = folder.appendingPathComponent(fileName)

        let content = buildMarkdown(sessions: week, generatedAt: now)

        do {
            try content.write(to: fileURL, atomically: true, encoding: .utf8)
            return fileURL
        } catch {
            print("WeeklyReport: write failed — \(error)")
            return nil
        }
    }

    private static func buildMarkdown(sessions: [FocusSession], generatedAt: Date) -> String {
        let dayFormatter = DateFormatter()
        dayFormatter.dateFormat = "yyyy-MM-dd"
        let weekFormatter = DateFormatter()
        weekFormatter.dateFormat = "yyyy 'week' ww"

        // Aggregates
        let kQualifying = sessions.filter { $0.countsTowardK }
        let totalMin = sessions.map(\.totalDurationSeconds).reduce(0, +) / 60
        let focusedMin = sessions.map(\.focusedSeconds).reduce(0, +) / 60
        let distractions = sessions.map(\.distractionCount).reduce(0, +)
        let avgFocus = sessions.isEmpty ? 0 : sessions.map(\.focusScore).reduce(0, +) / Double(sessions.count)

        // K rates per identity (sessions / 7 expected days — simple MVP calc)
        var kByIdentity: [Identity: Int] = [:]
        for s in kQualifying {
            guard let idKey = s.kIdentity, let id = Identity(rawValue: idKey) else { continue }
            kByIdentity[id, default: 0] += 1
        }

        // Venture distribution
        var ventureTime: [String: Int] = [:]
        for s in sessions {
            guard let v = s.venture else { continue }
            ventureTime[v, default: 0] += s.totalDurationSeconds / 60
        }

        // Trail progress
        var trailCount: [String: Int] = [:]
        for s in sessions where s.countsTowardK {
            guard let t = s.trail else { continue }
            trailCount[t, default: 0] += 1
        }

        // BUILD MARKDOWN
        var out: [String] = []
        out.append("# Loli Weekly Report — \(weekFormatter.string(from: generatedAt))")
        out.append("")
        out.append("*Generated: \(dayFormatter.string(from: generatedAt))*")
        out.append("")
        out.append("---")
        out.append("")
        out.append("## Summary")
        out.append("")
        out.append("| Metric | Value |")
        out.append("|---|---|")
        out.append("| Sessions completed | \(sessions.count) |")
        out.append("| K-qualifying (≥25 min) | \(kQualifying.count) |")
        out.append("| Total time | \(totalMin) min |")
        out.append("| Focused time | \(focusedMin) min |")
        out.append("| Total distractions | \(distractions) |")
        out.append("| Avg focus score | \(Int(avgFocus.rounded()))% |")
        out.append("")

        // K rates per identity
        out.append("## K rates (last 7 days)")
        out.append("")
        out.append("| Identity | K-qualifying sessions | Status |")
        out.append("|---|---|---|")
        for identity in Identity.allCases {
            let count = kByIdentity[identity] ?? 0
            let status: String
            if count == 0 { status = "⚠️ dormant" }
            else if count <= 2 { status = "slipping" }
            else { status = "✅ holding" }
            out.append("| \(identity.emoji) \(identity.displayName) | \(count) | \(status) |")
        }
        out.append("")

        // Venture distribution
        if !ventureTime.isEmpty {
            out.append("## Venture distribution")
            out.append("")
            out.append("| Venture | Minutes | % of total |")
            out.append("|---|---|---|")
            let sorted = ventureTime.sorted { $0.value > $1.value }
            for (venture, min) in sorted {
                let pct = totalMin > 0 ? Int(Double(min) / Double(totalMin) * 100) : 0
                let name = Venture(rawValue: venture)?.displayName ?? venture
                let emoji = Venture(rawValue: venture)?.emoji ?? "·"
                out.append("| \(emoji) \(name) | \(min) | \(pct)% |")
            }
            out.append("")
        }

        // Trail progress
        if !trailCount.isEmpty {
            out.append("## Trails walked")
            out.append("")
            out.append("| Trail | Identity | Steps this week |")
            out.append("|---|---|---|")
            let sorted = trailCount.sorted { $0.value > $1.value }
            for (key, count) in sorted {
                guard let trail = Trail(rawValue: key) else {
                    out.append("| \(key) | — | \(count) |")
                    continue
                }
                out.append("| \(trail.displayName) | \(trail.identity.emoji) \(trail.identity.displayName) | \(count) |")
            }
            out.append("")
        }

        // Narrative
        out.append("## What this week looks like")
        out.append("")
        out.append("- \(kQualifying.count) of \(sessions.count) sessions cleared the 25-min K threshold.")
        if let topVenture = ventureTime.max(by: { $0.value < $1.value }) {
            let name = Venture(rawValue: topVenture.key)?.displayName ?? topVenture.key
            let pct = totalMin > 0 ? Int(Double(topVenture.value) / Double(totalMin) * 100) : 0
            out.append("- Biggest time investment: **\(name)** at \(pct)% of focused minutes.")
        }
        for identity in Identity.allCases where (kByIdentity[identity] ?? 0) == 0 {
            out.append("- \(identity.emoji) **\(identity.displayName) identity dormant** — zero K-qualifying sessions. Re-budget or drop the claim.")
        }
        out.append("")

        out.append("---")
        out.append("")
        out.append("Related: [[Loli v2 spec|../../../10_Outputs/loli-v2-feature-spec-2026-04-18]]")
        out.append("")

        return out.joined(separator: "\n")
    }
}
