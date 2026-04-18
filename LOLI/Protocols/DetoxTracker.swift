import Foundation
import SwiftUI

/// 21-day dopamine detox tracker per Loli v2 spec.
/// Persists start date via UserDefaults so the counter survives app restarts.
/// Transitions to "sustained mode" on day 22+ (counter inverts direction — counts UP forever).
@MainActor
class DetoxTracker: ObservableObject {
    private let startKey = "loli.detox.startDate"

    @Published private(set) var startDate: Date?

    init() {
        if let timestamp = UserDefaults.standard.object(forKey: startKey) as? Date {
            self.startDate = timestamp
        }
    }

    // MARK: - State

    var isActive: Bool { startDate != nil }

    /// Current day in the 21-day protocol. nil if not started.
    /// Returns values from 1 upward. day > 21 means sustained mode.
    var currentDay: Int? {
        guard let start = startDate else { return nil }
        let calendar = Calendar.current
        let startDay = calendar.startOfDay(for: start)
        let today = calendar.startOfDay(for: Date())
        let diff = calendar.dateComponents([.day], from: startDay, to: today).day ?? 0
        return max(1, diff + 1)
    }

    var isInSustained: Bool {
        guard let day = currentDay else { return false }
        return day > 21
    }

    /// Days completed in sustained phase (post day 21).
    var sustainedDay: Int? {
        guard let day = currentDay, day > 21 else { return nil }
        return day - 21
    }

    var phase: Mood.DetoxPhase? {
        guard let day = currentDay else { return nil }
        return Mood.detoxPhase(for: day)
    }

    var phaseMessage: String? {
        guard let day = currentDay else { return nil }
        return Mood.detoxOpeningMessage(for: day)
    }

    // MARK: - Actions

    func start() {
        let now = Date()
        startDate = now
        UserDefaults.standard.set(now, forKey: startKey)
    }

    func reset() {
        startDate = nil
        UserDefaults.standard.removeObject(forKey: startKey)
    }
}
