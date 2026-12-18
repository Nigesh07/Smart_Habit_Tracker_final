import Foundation

struct TodayHabitItem: Identifiable, Equatable {
    var id: String { habit.id }
    let habit: HabitModel
    let status: HabitStatus
    let currentStreak: Int
}

struct DashboardModel: Equatable {
    let greeting: String
    let userName: String
    let formattedDate: String
    let motivationalMessage: String
    let totalScheduledToday: Int
    let completedToday: Int
    let pendingToday: Int
    let skippedToday: Int
    let completionPercentage: Double
    let currentStreakDays: Int
    let longestStreak: Int
    let weeklyCompletionPercentage: Double
    let weeklyCompletedCount: Int
    let weeklyScheduledCount: Int
    let weeklyCompletionValues: [Double]
    let weeklyDayLabels: [String]
    let todayHabits: [TodayHabitItem]

    var progressFraction: Double {
        completionPercentage / 100.0
    }
}
