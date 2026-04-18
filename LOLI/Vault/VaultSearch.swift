import Foundation

/// Fast keyword search across the Life OS vault markdown.
/// Used by the contradiction detector on session start.
/// Search is async + debounced by caller; results cached per query.
enum VaultSearch {
    struct Hit: Identifiable, Equatable {
        let id = UUID()
        let filePath: String
        let displayName: String
        let snippet: String
    }

    private static let vaultSubpath = "Documents/LifeOS"
    private static let skipFolders: Set<String> = [
        "09_Archive",      // raw ingest — too noisy
        ".obsidian",
        ".trash",
        ".git",
        "assets"
    ]

    /// Search for any of the given keywords (case-insensitive) in markdown files.
    /// Skips archive folders and files > 2 MB. Returns up to `limit` hits.
    static func search(keywords: [String], limit: Int = 6) -> [Hit] {
        guard !keywords.isEmpty else { return [] }
        let normalized = keywords
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() }
            .filter { $0.count >= 4 }   // skip short noise words
        guard !normalized.isEmpty else { return [] }

        let home = FileManager.default.homeDirectoryForCurrentUser
        let vault = home.appendingPathComponent(vaultSubpath, isDirectory: true)

        guard let enumerator = FileManager.default.enumerator(
            at: vault,
            includingPropertiesForKeys: [.isDirectoryKey, .fileSizeKey],
            options: [.skipsHiddenFiles]
        ) else { return [] }

        var hits: [Hit] = []

        for case let url as URL in enumerator {
            if hits.count >= limit { break }

            // Skip archive / infra folders
            let path = url.path
            if skipFolders.contains(where: { path.contains("/\($0)/") || path.hasSuffix("/\($0)") }) {
                continue
            }

            // Only markdown
            guard url.pathExtension == "md" else { continue }

            // Size guard
            let size = (try? url.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0
            if size > 2_000_000 { continue }

            guard let content = try? String(contentsOf: url, encoding: .utf8) else { continue }
            let lower = content.lowercased()

            // Must contain at least one keyword
            guard let matched = normalized.first(where: { lower.contains($0) }) else { continue }

            // Extract snippet around first match
            let snippet = extractSnippet(from: content, around: matched, lowercased: lower)
            let relative = url.path.replacingOccurrences(of: home.path + "/Documents/LifeOS/", with: "")
            let display = url.deletingPathExtension().lastPathComponent

            hits.append(Hit(
                filePath: relative,
                displayName: display,
                snippet: snippet
            ))
        }

        return hits
    }

    /// Extract up to ~180 chars around the first occurrence of `keyword`.
    private static func extractSnippet(from content: String, around keyword: String, lowercased: String) -> String {
        guard let range = lowercased.range(of: keyword) else {
            return String(content.prefix(180))
        }
        let startOffset = lowercased.distance(from: lowercased.startIndex, to: range.lowerBound)
        let contentStart = max(0, startOffset - 60)
        let contentEnd = min(content.count, startOffset + 120)

        let startIdx = content.index(content.startIndex, offsetBy: contentStart)
        let endIdx = content.index(content.startIndex, offsetBy: contentEnd)
        var snippet = String(content[startIdx..<endIdx])
            .replacingOccurrences(of: "\n", with: " ")
            .trimmingCharacters(in: .whitespaces)

        if contentStart > 0 { snippet = "…" + snippet }
        if contentEnd < content.count { snippet = snippet + "…" }
        return snippet
    }

    /// Tokenize a session name into searchable keywords (≥4 chars, deduped).
    static func tokenize(_ text: String) -> [String] {
        let stopWords: Set<String> = [
            "the", "and", "for", "with", "that", "this", "from", "what", "when", "your",
            "there", "their", "have", "been", "about", "write", "ship", "make", "work"
        ]
        return text
            .lowercased()
            .components(separatedBy: CharacterSet.alphanumerics.inverted)
            .filter { $0.count >= 4 && !stopWords.contains($0) }
            .reduce(into: [String]()) { acc, w in
                if !acc.contains(w) { acc.append(w) }
            }
    }
}
