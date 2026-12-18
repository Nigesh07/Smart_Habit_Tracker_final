import Foundation

enum DateHelper {
    static func gregorianCalendar(timeZone: TimeZone = .current) -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        calendar.locale = Locale(identifier: "en_US_POSIX")
        return calendar
    }

    private static func dateKeyFormatter(timeZone: TimeZone) -> DateFormatter {
        let formatter = DateFormatter()
        formatter.calendar = gregorianCalendar(timeZone: timeZone)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = timeZone
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter
    }

    static func dateKey(for date: Date, timeZone: TimeZone = .current) -> String {
        dateKeyFormatter(timeZone: timeZone).string(from: date)
    }

    static func date(fromDateKey dateKey: String, timeZone: TimeZone = .current) -> Date? {
        dateKeyFormatter(timeZone: timeZone).date(from: dateKey)
    }

    static func startOfDay(for date: Date, timeZone: TimeZone = .current) -> Date {
        gregorianCalendar(timeZone: timeZone).startOfDay(for: date)
    }

    static func addDays(_ days: Int, to date: Date, timeZone: TimeZone = .current) -> Date {
        let cal = gregorianCalendar(timeZone: timeZone)
        let base = cal.startOfDay(for: date)
        return cal.date(byAdding: .day, value: days, to: base) ?? base
    }

    static func daysBetween(_ start: Date, and end: Date, timeZone: TimeZone = .current) -> Int {
        let cal = gregorianCalendar(timeZone: timeZone)
        let startDay = cal.startOfDay(for: start)
        let endDay = cal.startOfDay(for: end)
        return cal.dateComponents([.day], from: startDay, to: endDay).day ?? 0
    }

    static func datesInRange(from start: Date, to end: Date, timeZone: TimeZone = .current) -> [Date] {
        let cal = gregorianCalendar(timeZone: timeZone)
        let startDay = cal.startOfDay(for: start)
        let endDay = cal.startOfDay(for: end)
        guard startDay <= endDay else { return [] }

        var result: [Date] = []
        var cursor = startDay
        while cursor <= endDay {
            result.append(cursor)
            guard let next = cal.date(byAdding: .day, value: 1, to: cursor), next > cursor else { break }
            cursor = next
        }
        return result
    }

    /// Returns Gregorian weekday index where 1 = Sunday ... 7 = Saturday.
    static func weekday(for date: Date, timeZone: TimeZone = .current) -> Int {
        gregorianCalendar(timeZone: timeZone).component(.weekday, from: date)
    }

    static func shortWeekdayLabel(_ weekday: Int) -> String {
        switch weekday {
        case 1: return "Sun"
        case 2: return "Mon"
        case 3: return "Tue"
        case 4: return "Wed"
        case 5: return "Thu"
        case 6: return "Fri"
        case 7: return "Sat"
        default: return ""
        }
    }

    static func singleLetterWeekday(_ weekday: Int) -> String {
        switch weekday {
        case 1: return "S"
        case 2: return "M"
        case 3: return "T"
        case 4: return "W"
        case 5: return "T"
        case 6: return "F"
        case 7: return "S"
        default: return ""
        }
    }

    static func displayDate(_ date: Date, timeZone: TimeZone = .current) -> String {
        let formatter = DateFormatter()
        formatter.calendar = gregorianCalendar(timeZone: timeZone)
        formatter.timeZone = timeZone
        formatter.dateStyle = .full
        formatter.timeStyle = .none
        return formatter.string(from: date)
    }

    static func shortDate(_ date: Date, timeZone: TimeZone = .current) -> String {
        let formatter = DateFormatter()
        formatter.calendar = gregorianCalendar(timeZone: timeZone)
        formatter.timeZone = timeZone
        formatter.dateFormat = "MMM d"
        return formatter.string(from: date)
    }

    static func formattedTime(hour: Int, minute: Int) -> String {
        var components = DateComponents()
        components.hour = hour
        components.minute = minute
        let cal = gregorianCalendar()
        let date = cal.date(from: components) ?? Date()
        let formatter = DateFormatter()
        formatter.timeStyle = .short
        formatter.dateStyle = .none
        return formatter.string(from: date)
    }

    static func greeting(for date: Date = Date(), timeZone: TimeZone = .current) -> String {
        let hour = gregorianCalendar(timeZone: timeZone).component(.hour, from: date)
        switch hour {
        case 5..<12: return "Good Morning"
        case 12..<17: return "Good Afternoon"
        case 17..<22: return "Good Evening"
        default: return "Good Night"
        }
    }
}
