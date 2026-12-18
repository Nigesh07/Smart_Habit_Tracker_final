import Foundation

struct HabitModel: Codable, Identifiable, Equatable, Hashable {
    let id: String
    let userId: String
    var title: String
    var category: HabitCategory
    var frequency: HabitFrequency
    var selectedWeekdays: [Int]
    var startDate: Date
    var reminderEnabled: Bool
    var reminderHour: Int
    var reminderMinute: Int
    var notes: String
    var isArchived: Bool
    var archivedAt: Date?
    var deletionPending: Bool
    var createdAt: Date
    var updatedAt: Date

    var effectiveWeekdays: [Int] {
        frequency.effectiveWeekdays(customWeekdays: selectedWeekdays)
    }

    var reminderTimeText: String? {
        guard reminderEnabled else { return nil }
        return DateHelper.formattedTime(hour: reminderHour, minute: reminderMinute)
    }

    var frequencySummary: String {
        frequency.summaryText(selectedWeekdays: selectedWeekdays)
    }

    init(
        id: String = UUID().uuidString,
        userId: String,
        title: String,
        category: HabitCategory,
        frequency: HabitFrequency,
        selectedWeekdays: [Int] = [],
        startDate: Date = Date(),
        reminderEnabled: Bool = false,
        reminderHour: Int = 9,
        reminderMinute: Int = 0,
        notes: String = "",
        isArchived: Bool = false,
        archivedAt: Date? = nil,
        deletionPending: Bool = false,
        createdAt: Date = Date(),
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.userId = userId
        self.title = title
        self.category = category
        self.frequency = frequency
        self.selectedWeekdays = frequency.effectiveWeekdays(customWeekdays: selectedWeekdays)
        self.startDate = startDate
        self.reminderEnabled = reminderEnabled
        self.reminderHour = reminderHour
        self.reminderMinute = reminderMinute
        self.notes = notes
        self.isArchived = isArchived
        self.archivedAt = archivedAt
        self.deletionPending = deletionPending
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }
}
