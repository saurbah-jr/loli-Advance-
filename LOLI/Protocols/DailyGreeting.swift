import Foundation

/// Tracks whether the user has seen today's opening K-check greeting.
/// Uses UserDefaults for persistence across app restarts.
enum DailyGreeting {
    private static let key = "loli.lastGreetedDate"

    /// True on the first open of a new calendar day.
    static var shouldShow: Bool {
        let last = UserDefaults.standard.object(forKey: key) as? Date
        guard let last else { return true }
        return !Calendar.current.isDateInToday(last)
    }

    static func markShown() {
        UserDefaults.standard.set(Date(), forKey: key)
    }

    static func reset() {
        UserDefaults.standard.removeObject(forKey: key)
    }
}
