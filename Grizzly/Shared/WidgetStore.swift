import Foundation
import WidgetKit

/// What the app and the widget share: recent word counts and the daily goal.
/// The widget only reads this; the app keeps it up to date. The TrackBear
/// token is never put here.
enum WidgetStore {
    static let wordsTodayKind = "WordsToday"
    private static let dailyWordGoalKey = "daily-word-goal"

    private static let appGroup = "group.ToastPhysics.Grizzly"
    private static let wordsByDayKey = "words-by-day"

    private static let defaults = UserDefaults(suiteName: appGroup) ?? .standard

    /// Zero means no goal is set.
    static var dailyWordGoal: Int {
        get { max(0, defaults.integer(forKey: dailyWordGoalKey)) }
        set {
            guard newValue != dailyWordGoal else { return }
            defaults.set(newValue, forKey: dailyWordGoalKey)
            reloadWidgets()
        }
    }

    /// Counts are stored per day, not as a single "today" number, so the
    /// widget can move on to a new day at midnight without the app running.
    static func words(on date: Date) -> Int {
        let wordsByDay = defaults.dictionary(forKey: wordsByDayKey) as? [String: Int]
        // Corrections can take a day below zero, which a gauge can't show.
        return max(0, wordsByDay?[dayKey(for: date)] ?? 0)
    }

    static func save(wordsByDay: [String: Int]) {
        defaults.set(wordsByDay, forKey: wordsByDayKey)
        reloadWidgets()
    }

    static func clearWords() {
        guard defaults.object(forKey: wordsByDayKey) != nil else { return }
        defaults.removeObject(forKey: wordsByDayKey)
        reloadWidgets()
    }

    static func reloadWidgets() {
        WidgetCenter.shared.reloadTimelines(ofKind: wordsTodayKind)
    }

    /// `YYYY-MM-DD` in the device's current time zone, matching the dates
    /// TrackBear uses.
    static func dayKey(for date: Date) -> String {
        let day = Calendar(identifier: .gregorian).dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", day.year ?? 0, day.month ?? 0, day.day ?? 0)
    }
}
