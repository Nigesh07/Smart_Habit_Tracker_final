import Foundation

struct DailyTrackingItem: Identifiable, Equatable {
    var id: String { habit.id }
    let habit: HabitModel
    let status: HabitStatus
    let currentStreak: Int
}

struct DailyTrackingModel: Equatable {
    let date: Date
    let formattedDate: String
    let scheduledItems: [DailyTrackingItem]
    let unscheduledCount: Int
}
