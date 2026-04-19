import Foundation

/// Reads the active Block file from `~/Documents/LifeOS/06_WorkOS/Lil Room/Blocks/`.
/// Returns block name, outcome, KPIs. Read-only — does NOT write back changes.
/// Used for surfacing block context in the dashboard + flagging off-block sessions.
enum BlockReader {
    struct Block: Equatable {
        let name: String
        let dates: String
        let outcome: String
        let kpis: [KPI]
    }

    struct KPI: Identifiable, Equatable {
        let id = UUID()
        let number: String
        let name: String
        let target: String
        let current: String
    }






    private static let blocksPath = "Documents/LifeOS/06_WorkOS/Lil Room/Blocks"

    /// Loads the most recent (highest-numbered) active block file in the Blocks folder.
    /// Looks for frontmatter `status: active`. Falls back to most-recently-modified file.
    static func loadActiveBlock() -> Block? {
        let home = FileManager.default.homeDirectoryForCurrentUser
        let folder = home.appendingPathComponent(blocksPath, isDirectory: true)
        guard let contents = try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: [.contentModificationDateKey]) else {
            return nil
        }

        // Match "Block N ..." where N is a digit. Rejects "Block Template", "Block Log", etc.
        let blockFiles = contents.filter { url in
            guard url.pathExtension == "md",
                  url.lastPathComponent.hasPrefix("Block ") else { return false }
            let afterPrefix = url.lastPathComponent.dropFirst("Block ".count)
            return afterPrefix.first?.isNumber == true
        }

        // Prefer files with `status: active` inside the frontmatter block (not anywhere in the body).
        let activeFile = blockFiles.first { file in
            guard let text = try? String(contentsOf: file, encoding: .utf8) else { return false }
            return frontmatterContains(text, needle: "status: active")
        }

        let target: URL? = activeFile ?? blockFiles.sorted {
            let d1 = (try? $0.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate) ?? .distantPast
            let d2 = (try? $1.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate) ?? .distantPast
            return d1 > d2
        }.first

        guard let url = target,
              let content = try? String(contentsOf: url, encoding: .utf8) else {
            return nil
        }

        return parse(content, fileName: url.deletingPathExtension().lastPathComponent)
    }

    static func parse(_ content: String, fileName: String) -> Block? {
        // Dates from the filename: "Block 1 (Apr 13 — Apr 19)"
        var name = fileName
        var dates = ""
        if let parenStart = fileName.firstIndex(of: "("),
           let parenEnd = fileName.lastIndex(of: ")") {
            name = String(fileName[..<parenStart]).trimmingCharacters(in: .whitespaces)
            dates = String(fileName[fileName.index(after: parenStart)..<parenEnd])
        }

        // Outcome: first `> ...` block after the `## Block N — one outcome` heading, OR the first heading with "outcome".
        var outcome = ""
        let lines = content.components(separatedBy: "\n")
        var inOutcomeSection = false
        for line in lines {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            if trimmed.contains("one outcome") || trimmed.contains("Block outcome") {
                inOutcomeSection = true
                continue
            }
            if inOutcomeSection {
                if trimmed.hasPrefix("> ") {
                    outcome = String(trimmed.dropFirst(2))
                        .trimmingCharacters(in: CharacterSet(charactersIn: "* "))
                    break
                }
                if trimmed.hasPrefix("## ") {
                    break // left the section
                }
            }
        }

        // KPIs — look for the table that starts after a KPI heading.
        var kpis: [KPI] = []
        var inKPITable = false
        var tableHeaderSeen = false
        for line in lines {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            if trimmed.contains("KPIs for") || trimmed.lowercased().contains("## kpi") {
                inKPITable = true
                tableHeaderSeen = false
                continue
            }
            if inKPITable {
                if trimmed.hasPrefix("## ") {
                    inKPITable = false
                    continue
                }
                if !trimmed.hasPrefix("|") { continue }
                if !tableHeaderSeen {
                    if trimmed.contains("---") {
                        tableHeaderSeen = true
                    }
                    continue
                }
                // Parse a row: | # | KPI | Target | Current | ... |
                let cols = trimmed
                    .split(separator: "|", omittingEmptySubsequences: false)
                    .map { $0.trimmingCharacters(in: .whitespaces) }
                    .filter { !$0.isEmpty }
                if cols.count >= 4 {
                    kpis.append(KPI(
                        number: cols[0],
                        name: cols[1].replacingOccurrences(of: "**", with: ""),
                        target: cols[2],
                        current: cols[3]
                    ))
                }
            }
        }

        return Block(name: name, dates: dates, outcome: outcome, kpis: kpis)
    }

    private static func frontmatterContains(_ content: String, needle: String) -> Bool {
        let lines = content.components(separatedBy: "\n")
        guard lines.first == "---" else { return false }
        for i in 1..<lines.count {
            if lines[i] == "---" { return false }
            if lines[i].contains(needle) { return true }
        }
        return false
    }
}
