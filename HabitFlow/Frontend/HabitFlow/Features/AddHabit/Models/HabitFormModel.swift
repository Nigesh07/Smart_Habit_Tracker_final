import Foundation

struct HabitFormModel: Equatable {
    var title: String = ""
    var category: HabitCategory = .fitness
    var frequency: HabitFrequency = .daily
    var selectedWeekdays: [Int] = HabitFrequency.daily.defaultWeekdays
    var startDate: Date = Date()
    var reminderEnabled: Bool = false
    var reminderTime: Date = HabitFormModel.defaultReminderTime()
    var notes: String = ""

    var reminderHour: Int {
        DateHelper.gregorianCalendar().component(.hour, from: reminderTime)
    }

    var reminderMinute: Int {
        DateHelper.gregorianCalendar().component(.minute, from: reminderTime)
    }

    init() {}

    init(from habit: HabitModel) {
        self.title = habit.title
        self.category = habit.category
        self.frequency = habit.frequency
        self.selectedWeekdays = habit.effectiveWeekdays
        self.startDate = habit.startDate
        self.reminderEnabled = habit.reminderEnabled
        self.reminderTime = HabitFormModel.dateFrom(hour: habit.reminderHour, minute: habit.reminderMinute)
        self.notes = habit.notes
    }

    func validate() -> String? {
        if let error = Validators.validateHabitTitle(title).errorMessage {
            return error
        }
        if let error = Validators.validateWeekdays(frequency: frequency, selectedWeekdays: selectedWeekdays).errorMessage {
            return error
        }
        if let error = Validators.validateReminder(
            enabled: reminderEnabled,
            hour: reminderHour,
            minute: reminderMinute
        ).errorMessage {
            return error
        }
        return nil
    }

    static func defaultReminderTime() -> Date {
        dateFrom(hour: 9, minute: 0)
    }

    static func dateFrom(hour: Int, minute: Int) -> Date {
        var components = DateComponents()
        components.hour = hour
        components.minute = minute
        return DateHelper.gregorianCalendar().date(from: components) ?? Date()
    }
}
