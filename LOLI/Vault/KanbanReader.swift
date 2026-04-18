import Foundation

/// Parses Obsidian Kanban plugin markdown files.
/// Format:
///   ## Column Name
///   - [ ] Task text
///   - [x] Completed task
///
/// Returns a flat list of cards per column (no nesting).
/// Strips common emoji prefixes and `✅ YYYY-MM-DD` completion markers.
enum KanbanReader {
    struct Card: Identifiable, Equatable {
        let id = UUID()
        let title: String
        let isDone: Bool
        let column: String
    }

    private static let kanbanPath = "Documents/LifeOS/06_WorkOS/Lil Room/Blocks/Backlog Kanban.md"

    static func loadCards() -> [Card] {
        let home = FileManager.default.homeDirectoryForCurrentUser
        let fileURL = home.appendingPathComponent(kanbanPath)
        guard let raw = try? String(contentsOf: fileURL, encoding: .utf8) else {
            return []
        }
        return parse(raw)
    }

    /// In-progress and backlog cards only (skip Handed Off).
    static func loadActiveCards() -> [Card] {
        loadCards().filter { card in
            !card.isDone && !card.column.localizedCaseInsensitiveContains("Handed Off")
        }
    }

    static func parse(_ content: String) -> [Card] {
        var cards: [Card] = []
        var currentColumn = ""

        for rawLine in content.components(separatedBy: "\n") {
            let line = rawLine.trimmingCharacters(in: .whitespaces)

            // Column heading: "## Column Name" (skip the frontmatter and settings blocks)
            if line.hasPrefix("## ") {
                let title = String(line.dropFirst(3)).trimmingCharacters(in: .whitespaces)
                // Strip leading emoji (common in Obsidian kanban)
                currentColumn = stripLeadingEmoji(title)
                continue
            }

            // Card line: "- [ ] ..." or "- [x] ..."
            if line.hasPrefix("- [ ] ") || line.hasPrefix("- [x] ") {
                let isDone = line.hasPrefix("- [x] ")
                let rawTitle = String(line.dropFirst(6))
                let cleaned = cleanCardTitle(rawTitle)
                if !cleaned.isEmpty && !currentColumn.isEmpty {
                    cards.append(Card(title: cleaned, isDone: isDone, column: currentColumn))
                }
            }
        }

        return cards
    }

    /// Remove leading emoji prefix like "🔨 " or "🧠 " from card titles.
    private static func stripLeadingEmoji(_ text: String) -> String {
        var s = text
        while let first = s.unicodeScalars.first, first.properties.isEmoji || first == " " {
            s.removeFirst()
            if first == " " { break }
        }
        return s.trimmingCharacters(in: .whitespaces)
    }

    /// Remove trailing `✅ 2026-04-15` completion markers, `🔺` flags, and leading emoji.
    private static func cleanCardTitle(_ raw: String) -> String {
        var s = raw
        // Strip trailing `✅ YYYY-MM-DD` pattern if present
        if let range = s.range(of: "✅ \\d{4}-\\d{2}-\\d{2}", options: .regularExpression) {
            s = String(s[..<range.lowerBound])
        }
        // Strip trailing backslash from kanban plugin quirks
        s = s.replacingOccurrences(of: "\\", with: "")
        // Strip leading emoji + space
        s = stripLeadingEmoji(s)
        return s.trimmingCharacters(in: .whitespaces)
    }
}
