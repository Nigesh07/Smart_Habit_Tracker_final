import Foundation

struct CalendarDayStatus: Identifiable, Equatable {
    var id: String { dateKey }
    let date: Date
    let dateKey: String
    let dayNumber: Int
    let isScheduled: Bool
    let isFuture: Bool
    let status: HabitStatus?
    let isMissed: Bool
}

struct HabitHistoryEntry: Identifiable, Equatable {
    var id: String { dateKey }
    let dateKey: String
    let date: Date
    let status: HabitStatus?
    let isScheduled: Bool
    let isMissed: Bool
}

struct HabitMetricsModel: Equatable {
    let habit: HabitModel
    let streakMetrics: HabitStreakMetrics
    let isScheduledToday: Bool
    let todayStatus: HabitStatus
    let weeklyChartPoints: [DailyChartPoint]
    let calendarDays: [CalendarDayStatus]
    let historyEntries: [HabitHistoryEntry]
}
