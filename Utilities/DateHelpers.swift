import Foundation

/// Calendar helpers shared by the views.
///
/// The week always starts on Monday, independent of the user's region
/// settings, because the app's week strip is Monday to Sunday.
enum DateHelpers {
    static var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .current
        calendar.firstWeekday = 2 // Monday
        return calendar
    }

    /// Start of `date` at midnight in the current time zone.
    static func startOfDay(_ date: Date) -> Date {
        calendar.startOfDay(for: date)
    }

    static func isFutureDay(_ date: Date, relativeTo today: Date = Date()) -> Bool {
        startOfDay(date) > startOfDay(today)
    }

    /// First day (Monday) of the week containing `date`.
    static func weekStart(for date: Date) -> Date {
        calendar.dateInterval(of: .weekOfYear, for: date)?.start ?? startOfDay(date)
    }

    /// The seven days of the week that starts on `weekStart`, Monday first.
    static func days(inWeekStarting weekStart: Date) -> [Date] {
        let start = Self.weekStart(for: weekStart)
        return (0..<7).compactMap { offset in
            calendar.date(byAdding: .day, value: offset, to: start)
        }
    }

    /// 0 for Monday ... 6 for Sunday.
    static func weekdayIndex(of date: Date) -> Int {
        let weekday = calendar.component(.weekday, from: date) // 1 = Sunday ... 7 = Saturday
        return (weekday + 5) % 7
    }

    static func isSameDay(_ lhs: Date, _ rhs: Date) -> Bool {
        calendar.isDate(lhs, inSameDayAs: rhs)
    }

    static func isSameWeek(_ lhs: Date, _ rhs: Date) -> Bool {
        calendar.isDate(lhs, equalTo: rhs, toGranularity: .weekOfYear)
    }

    static func addDays(_ days: Int, to date: Date) -> Date {
        calendar.date(byAdding: .day, value: days, to: date) ?? date
    }

    static func addWeeks(_ weeks: Int, to date: Date) -> Date {
        calendar.date(byAdding: .weekOfYear, value: weeks, to: date) ?? date
    }

    static func addMonths(_ months: Int, to date: Date) -> Date {
        calendar.date(byAdding: .month, value: months, to: date) ?? date
    }

    /// "Monday, December 21" style long title for the selected day.
    static func longDayTitle(for date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale.current
        formatter.dateFormat = "EEEE, MMMM d"
        return formatter.string(from: date)
    }

    /// Short weekday label: "Mon", "Tue", ...
    static func shortWeekday(for date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale.current
        formatter.dateFormat = "EEE"
        return formatter.string(from: date)
    }

    /// Numeric day of the month: "21".
    static func dayNumber(for date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale.current
        formatter.dateFormat = "d"
        return formatter.string(from: date)
    }

    /// "Dec 21 – Dec 27, 2026" style label for the whole displayed week.
    static func weekRangeText(for weekStart: Date) -> String {
        let days = days(inWeekStarting: weekStart)
        guard let first = days.first, let last = days.last else { return "" }

        let calendar = self.calendar
        let sameMonth = calendar.isDate(first, equalTo: last, toGranularity: .month)
        let sameYear = calendar.isDate(first, equalTo: last, toGranularity: .year)

        let dayFormatter = DateFormatter()
        dayFormatter.locale = Locale.current
        dayFormatter.dateFormat = "d"

        if sameMonth && sameYear {
            let monthFormatter = DateFormatter()
            monthFormatter.locale = Locale.current
            monthFormatter.dateFormat = "MMMM yyyy"
            return "\(dayFormatter.string(from: first))–\(dayFormatter.string(from: last)) \(monthFormatter.string(from: first))"
        }

        let shortFormatter = DateFormatter()
        shortFormatter.locale = Locale.current
        shortFormatter.dateStyle = .short
        return "\(shortFormatter.string(from: first)) – \(shortFormatter.string(from: last))"
    }

    /// "This Week" when the week contains today, otherwise "Week of Dec 21".
    static func weekTitle(for weekStart: Date, today: Date = Date()) -> String {
        if isSameWeek(weekStart, today) {
            return "This Week"
        }
        let formatter = DateFormatter()
        formatter.locale = Locale.current
        formatter.dateStyle = .medium
        formatter.timeStyle = .none
        return "Week of \(formatter.string(from: weekStart))"
    }
}
