import Foundation

struct HabitScheduleModel: Codable, Identifiable, Equatable, Hashable {
    let id: String
    var frequency: HabitFrequency
    var selectedWeekdays: [Int]
    var effectiveDate: Date

    var effectiveWeekdays: [Int] {
        frequency.effectiveWeekdays(customWeekdays: selectedWeekdays)
    }

    init(
        id: String = UUID().uuidString,
        frequency: HabitFrequency,
        selectedWeekdays: [Int],
        effectiveDate: Date
    ) {
        self.id = id
        self.frequency = frequency
        self.selectedWeekdays = frequency.effectiveWeekdays(customWeekdays: selectedWeekdays)
        self.effectiveDate = effectiveDate
    }
}

enum LifecycleEventType: String, Codable, Equatable, Hashable {
    case created
    case archived
    case restored
}

struct HabitLifecycleEvent: Codable, Identifiable, Equatable, Hashable {
    let id: String
    var eventType: LifecycleEventType
    var effectiveDate: Date

    init(
        id: String = UUID().uuidString,
        eventType: LifecycleEventType,
        effectiveDate: Date
    ) {
        self.id = id
        self.eventType = eventType
        self.effectiveDate = effectiveDate
    }
}
