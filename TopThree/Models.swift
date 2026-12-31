import Foundation

enum Area: String, Codable, CaseIterable, Identifiable {
    case work, study, home, health
    var id: Self { self }
    var title: String { rawValue.capitalized }
    var symbol: String {
        switch self {
        case .work: "briefcase"
        case .study: "book"
        case .home: "house"
        case .health: "heart"
        }
    }
}

struct TaskItem: Codable, Identifiable, Equatable {
    var id = UUID()
    var title: String
    var area: Area
    /// Start of the planned day.
    var day: Date
    var isTop: Bool
    var isDone = false
    var reminder: Date?
}

struct Habit: Codable, Identifiable, Equatable {
    var id = UUID()
    var title: String
    var doneDays: Set<String> = []
    /// Only the hour and minute are used.
    var reminder: Date?

    func isDone(on date: Date) -> Bool { doneDays.contains(date.dayKey) }

    /// Consecutive days up to today. An unticked today does not break the streak.
    func streak(today: Date = .now) -> Int {
        var day = isDone(on: today) ? today : today.adding(days: -1)
        var count = 0
        while isDone(on: day) {
            count += 1
            day = day.adding(days: -1)
        }
        return count
    }
}

struct Preferences: Codable, Equatable {
    var morningEnabled = true
    var morningMinutes = 8 * 60
}

struct Library: Codable {
    var tasks: [TaskItem] = []
    var habits: [Habit] = []
    var settings = Preferences()
}

extension Date {
    var startOfDay: Date { Calendar.current.startOfDay(for: self) }

    func adding(days: Int) -> Date {
        Calendar.current.date(byAdding: .day, value: days, to: self) ?? self
    }

    var dayKey: String {
        let c = Calendar(identifier: .gregorian).dateComponents([.year, .month, .day], from: self)
        return String(format: "%04d-%02d-%02d", c.year ?? 0, c.month ?? 0, c.day ?? 0)
    }

    /// The same clock time, moved onto another day.
    func moved(to day: Date) -> Date {
        let time = Calendar.current.dateComponents([.hour, .minute], from: self)
        return Calendar.current.date(bySettingHour: time.hour ?? 9, minute: time.minute ?? 0, second: 0, of: day) ?? day
    }
}
