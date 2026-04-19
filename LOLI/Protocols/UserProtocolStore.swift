import Foundation

/// User-defined protocols beyond the built-in detox tracker.
/// Persists as JSON in ~/Library/Application Support/LOLI/protocols.json.
/// Active protocols auto-attach to sessions created during their date range.
struct UserProtocol: Codable, Identifiable, Equatable {
    var id: UUID = UUID()
    var name: String
    var startDate: Date
    var endDate: Date?         // nil = ongoing
    var note: String?
    var emoji: String?

    var isActive: Bool {
        let now = Date()
        if now < startDate { return false }
        if let end = endDate, now > end { return false }
        return true
    }

    /// Slug used in session tags — "hyrox block" → "hyrox-block"
    var slug: String {
        let allowed = CharacterSet.alphanumerics.union(CharacterSet(charactersIn: "-"))
        return name
            .lowercased()
            .replacingOccurrences(of: " ", with: "-")
            .components(separatedBy: allowed.inverted)
            .joined()
    }

    /// Progress 0..1 for time-bound protocols, nil for ongoing.
    var progress: Double? {
        guard let end = endDate else { return nil }
        let total = end.timeIntervalSince(startDate)
        guard total > 0 else { return nil }
        let elapsed = Date().timeIntervalSince(startDate)
        return max(0, min(1, elapsed / total))
    }

    /// Days remaining for time-bound; nil for ongoing.
    var daysRemaining: Int? {
        guard let end = endDate else { return nil }
        let calendar = Calendar.current
        let days = calendar.dateComponents([.day], from: Date(), to: end).day ?? 0
        return max(0, days)
    }
}

@MainActor
class UserProtocolStore: ObservableObject {
    @Published var protocols: [UserProtocol] = []

    private let fileURL: URL

    init() {
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        let loliDir = appSupport.appendingPathComponent("LOLI", isDirectory: true)
        try? FileManager.default.createDirectory(at: loliDir, withIntermediateDirectories: true)
        self.fileURL = loliDir.appendingPathComponent("protocols.json")
        load()
    }

    func add(_ p: UserProtocol) {
        protocols.append(p)
        persist()
    }

    func remove(id: UUID) {
        protocols.removeAll { $0.id == id }
        persist()
    }

    var activeProtocols: [UserProtocol] {
        protocols.filter { $0.isActive }
    }

    var activeSlugs: [String] {
        activeProtocols.map { $0.slug }
    }

    private func load() {
        guard FileManager.default.fileExists(atPath: fileURL.path) else { return }
        guard let data = try? Data(contentsOf: fileURL) else { return }
        guard let decoded = try? JSONDecoder().decode([UserProtocol].self, from: data) else { return }
        protocols = decoded
    }

    private func persist() {
        guard let data = try? JSONEncoder().encode(protocols) else { return }
        try? data.write(to: fileURL, options: .atomic)
    }
}
