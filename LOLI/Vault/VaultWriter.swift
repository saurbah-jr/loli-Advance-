import Foundation

/// Dual-writes completed FocusSessions as markdown to the Life OS vault.
/// Path: ~/Documents/LifeOS/02_Logs/Loli Sessions/YYYY-MM.md
/// Format: yaml frontmatter block per entry, matches loli-v2-feature-spec-2026-04-18.md.
///
/// Silent-fails on any I/O error — vault writing is best-effort and must NOT
/// block or crash the normal session-save flow in SessionStore.
enum VaultWriter {
    private static let vaultSubpath = "Documents/LifeOS/02_Logs/Loli Sessions"

    static func append(_ session: FocusSession) {
        // Only log completed sessions. Stopped/aborted sessions stay in JSON only.
        guard session.completed else { return }

        let home = FileManager.default.homeDirectoryForCurrentUser
        let folder = home.appendingPathComponent(vaultSubpath, isDirectory: true)

        do {
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        } catch {
            print("VaultWriter: folder create failed — \(error)")
            return
        }

        let monthFormatter = DateFormatter()
        monthFormatter.dateFormat = "yyyy-MM"
        let fileName = "\(monthFormatter.string(from: session.startTime)).md"
        let fileURL = folder.appendingPathComponent(fileName)

        let entry = formatEntry(session)

        do {
            if FileManager.default.fileExists(atPath: fileURL.path) {
                // Append to existing month file
                let existing = (try? String(contentsOf: fileURL, encoding: .utf8)) ?? ""
                let combined = existing.hasSuffix("\n")
                    ? existing + "\n" + entry
                    : existing + "\n\n" + entry
                try combined.write(to: fileURL, atomically: true, encoding: .utf8)
            } else {
                // Fresh month file — add header
                let header = "# Loli Sessions — \(monthFormatter.string(from: session.startTime))\n\n"
                try (header + entry).write(to: fileURL, atomically: true, encoding: .utf8)
            }
        } catch {
            print("VaultWriter: append failed — \(error)")
        }
    }

    private static func formatEntry(_ session: FocusSession) -> String {
        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "yyyy-MM-dd"
        let timeFormatter = DateFormatter()
        timeFormatter.dateFormat = "HH:mm"

        let durationMin = session.totalDurationSeconds / 60
        let focusScore = Int(session.focusScore.rounded())

        var lines: [String] = []
        lines.append("---")
        lines.append("date: \(dateFormatter.string(from: session.startTime))")
        lines.append("time_start: \(timeFormatter.string(from: session.startTime))")
        lines.append("duration_min: \(durationMin)")
        lines.append("focus_score: \(focusScore)")
        lines.append("distractions: \(session.distractionCount)")
        lines.append("timer_resets: \(session.timerResetCount)")

        if let v = session.venture { lines.append("venture: \(v)") }
        if let t = session.trail { lines.append("trail: \(t)") }
        if let x = session.xCapability { lines.append("x_capability: \(x)") }
        if let k = session.kIdentity { lines.append("k_identity: \(k)") }
        if !session.protocols.isEmpty {
            let joined = session.protocols.joined(separator: ", ")
            lines.append("protocols: [\(joined)]")
        }
        if let kpi = session.kpiAffected { lines.append("kpi_affected: \(kpi)") }
        lines.append("counts_toward_k: \(session.countsTowardK)")
        if session.thinkingTaxSeconds > 0 {
            lines.append("thinking_tax_s: \(session.thinkingTaxSeconds)")
        }
        lines.append("---")
        lines.append("")
        lines.append("## Y: \(session.name)")
        if let why = session.whyZ, !why.isEmpty {
            lines.append("")
            lines.append("**Why (Z):** \(why)")
        }

        return lines.joined(separator: "\n")
    }
}
