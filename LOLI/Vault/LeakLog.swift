import Foundation

/// 1-tap dopamine-leak logger per Loli v2 spec.
/// Append-only markdown log at `~/Documents/LifeOS/02_Logs/Loli Sessions/detox-leaks.md`.
/// No counter reset — logs are data, not punishment (character rule 4).
enum LeakLog {
    private static let filePath = "Documents/LifeOS/02_Logs/Loli Sessions/detox-leaks.md"

    /// Log a leak entry with timestamp + optional detox day.
    @discardableResult
    static func append(detoxDay: Int?, note: String? = nil) -> URL? {
        let home = FileManager.default.homeDirectoryForCurrentUser
        let url = home.appendingPathComponent(filePath)

        // Ensure folder exists
        let folder = url.deletingLastPathComponent()
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)

        let now = Date()
        let dayFormatter = DateFormatter()
        dayFormatter.dateFormat = "yyyy-MM-dd HH:mm"
        let stamp = dayFormatter.string(from: now)

        let dayPart = detoxDay.map { " · detox day \($0)" } ?? ""
        let notePart = (note.map { $0.isEmpty ? nil : " — \($0)" } ?? nil) ?? ""
        let line = "- \(stamp)\(dayPart)\(notePart)\n"

        do {
            if FileManager.default.fileExists(atPath: url.path) {
                let handle = try FileHandle(forWritingTo: url)
                defer { try? handle.close() }
                try handle.seekToEnd()
                if let data = line.data(using: .utf8) {
                    try handle.write(contentsOf: data)
                }
            } else {
                let header = "# Detox leak log\n\nAppend-only. Timestamps + optional one-word reason. Counter does not reset — this is data, not punishment.\n\n"
                try (header + line).write(to: url, atomically: true, encoding: .utf8)
            }
            return url
        } catch {
            print("LeakLog: append failed — \(error)")
            return nil
        }
    }

    /// Count total leaks logged (all time).
    static func countAll() -> Int {
        let home = FileManager.default.homeDirectoryForCurrentUser
        let url = home.appendingPathComponent(filePath)
        guard let content = try? String(contentsOf: url, encoding: .utf8) else { return 0 }
        return content.components(separatedBy: "\n").filter { $0.hasPrefix("- ") }.count
    }

    /// Count leaks in the last N days.
    static func countRecent(days: Int) -> Int {
        let home = FileManager.default.homeDirectoryForCurrentUser
        let url = home.appendingPathComponent(filePath)
        guard let content = try? String(contentsOf: url, encoding: .utf8) else { return 0 }

        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd HH:mm"
        let cutoff = Calendar.current.date(byAdding: .day, value: -days, to: Date()) ?? Date()

        var count = 0
        for line in content.components(separatedBy: "\n") {
            guard line.hasPrefix("- ") else { continue }
            // Extract timestamp: "- 2026-04-18 12:30 · ..."
            let after = line.dropFirst(2)
            guard after.count >= 16 else { continue }
            let stampStr = String(after.prefix(16))
            if let date = formatter.date(from: stampStr), date >= cutoff {
                count += 1
            }
        }
        return count
    }
}
