import Foundation

enum HabitFrequency: String, CaseIterable, Codable, Identifiable, Hashable {
    case daily
    case weekdays
    case weekends
    case custom

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .daily: return "Daily"
        case .weekdays: return "Weekdays"
        case .weekends: return "Weekends"
        case .custom: return "Custom"
        }
    }

    var defaultWeekdays: [Int] {
        switch self {
        case .daily: return [1, 2, 3, 4, 5, 6, 7]
        case .weekdays: return [2, 3, 4, 5, 6]
        case .weekends: return [1, 7]
        case .custom: return [2, 4, 6]
        }
    }

    func effectiveWeekdays(customWeekdays: [Int]) -> [Int] {
        switch self {
        case .daily:
            return [1, 2, 3, 4, 5, 6, 7]
        case .weekdays:
            return [2, 3, 4, 5, 6]
        case .weekends:
            return [1, 7]
        case .custom:
            return Array(Set(customWeekdays.filter { (1...7).contains($0) })).sorted()
        }
    }

    func summaryText(selectedWeekdays: [Int]) -> String {
        switch self {
        case .daily:
            return "Every day"
        case .weekdays:
            return "Mon – Fri"
        case .weekends:
            return "Sat & Sun"
        case .custom:
            let days = effectiveWeekdays(customWeekdays: selectedWeekdays)
            if days.isEmpty { return "Custom" }
            if days.count == 7 { return "Every day" }
            return days.map { DateHelper.shortWeekdayLabel($0) }.joined(separator: ", ")
        }
    }
}
