import Foundation

extension Date {
    func dateKey(in timeZone: TimeZone = .current) -> String {
        DateHelper.dateKey(for: self, timeZone: timeZone)
    }

    func startOfDay(in timeZone: TimeZone = .current) -> Date {
        DateHelper.startOfDay(for: self, timeZone: timeZone)
    }

    func weekdayIndex(in timeZone: TimeZone = .current) -> Int {
        DateHelper.weekday(for: self, timeZone: timeZone)
    }

    func addingDays(_ days: Int, in timeZone: TimeZone = .current) -> Date {
        DateHelper.addDays(days, to: self, timeZone: timeZone)
    }

    func isSameCalendarDay(as other: Date, in timeZone: TimeZone = .current) -> Bool {
        DateHelper.dateKey(for: self, timeZone: timeZone) == DateHelper.dateKey(for: other, timeZone: timeZone)
    }
}
