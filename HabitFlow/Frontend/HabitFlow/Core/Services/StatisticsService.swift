import Foundation

struct DailyChartPoint: Identifiable, Equatable {
    var id: String { dateKey }
    let dateKey: String
    let date: Date
    let label: String
    let completedCount: Int
    let scheduledCount: Int
    let completionPercentage: Double
}

struct CategoryStatItem: Identifiable, Equatable {
    var id: String { category.rawValue }
    let category: HabitCategory
    let habitCount: Int
    let completedCount: Int
}

struct HabitConsistencyItem: Equatable {
    let habit: HabitModel
    let metrics: HabitStreakMetrics
}

struct AggregatedStatistics: Equatable {
    let overallCompletionPercentage: Double
    let totalCompletedOccurrences: Int
    let totalPendingToday: Int
    let totalSkippedOccurrences: Int
    let currentStreakDays: Int
    let longestStreak: Int
    let mostConsistentHabit: HabitConsistencyItem?
    let weeklyChartPoints: [DailyChartPoint]
    let monthlyChartPoints: [DailyChartPoint]
    let categoryDistribution: [CategoryStatItem]
}

final class StatisticsService {
    private let scheduleService: HabitScheduleService
    private let streakService: StreakCalculationService

    init(
        scheduleService: HabitScheduleService = HabitScheduleService(),
        streakService: StreakCalculationService = StreakCalculationService()
    ) {
        self.scheduleService = scheduleService
        self.streakService = streakService
    }

    func computeStatistics(
        habits: [HabitModel],
        logsByHabitId: [String: [String: HabitLogModel]],
        scheduleHistoriesByHabitId: [String: [HabitScheduleModel]] = [:],
        lifecycleHistoriesByHabitId: [String: [HabitLifecycleEvent]] = [:],
        referenceDate: Date = Date(),
        timeZone: TimeZone = .current
    ) -> AggregatedStatistics {
        let activeHabits = habits.filter { !$0.isArchived && !$0.deletionPending }
        let allVisibleHabits = habits.filter { !$0.deletionPending }
        let today = DateHelper.startOfDay(for: referenceDate, timeZone: timeZone)
        let todayKey = DateHelper.dateKey(for: today, timeZone: timeZone)

        var totalScheduledAcrossAll = 0
        var totalCompletedAcrossAll = 0
        var totalSkippedAcrossAll = 0
        var totalPendingToday = 0
        var maxLongestStreak = 0
        var bestHabit: HabitConsistencyItem?

        for habit in allVisibleHabits {
            let habitLogs = logsByHabitId[habit.id] ?? [:]
            let schedules = scheduleHistoriesByHabitId[habit.id] ?? []
            let lifecycles = lifecycleHistoriesByHabitId[habit.id] ?? []

            let metrics = streakService.calculateMetrics(
                for: habit,
                logsByDateKey: habitLogs,
                scheduleHistory: schedules,
                lifecycleHistory: lifecycles,
                referenceDate: today,
                timeZone: timeZone
            )

            totalScheduledAcrossAll += metrics.totalScheduledUpToToday
            totalCompletedAcrossAll += metrics.totalCompleted
            totalSkippedAcrossAll += metrics.totalSkipped
            maxLongestStreak = max(maxLongestStreak, metrics.longestStreak)

            if !habit.isArchived && metrics.totalScheduledUpToToday > 0 {
                if let currentBest = bestHabit {
                    if metrics.overallCompletionRate > currentBest.metrics.overallCompletionRate ||
                        (metrics.overallCompletionRate == currentBest.metrics.overallCompletionRate &&
                         metrics.totalCompleted > currentBest.metrics.totalCompleted) {
                        bestHabit = HabitConsistencyItem(habit: habit, metrics: metrics)
                    }
                } else {
                    bestHabit = HabitConsistencyItem(habit: habit, metrics: metrics)
                }
            }
        }

        for habit in activeHabits {
            let schedules = scheduleHistoriesByHabitId[habit.id] ?? []
            let lifecycles = lifecycleHistoriesByHabitId[habit.id] ?? []
            let isScheduledToday = scheduleService.isHabitScheduled(
                habit: habit,
                on: today,
                scheduleHistory: schedules,
                lifecycleHistory: lifecycles,
                timeZone: timeZone
            )
            if isScheduledToday {
                let status = logsByHabitId[habit.id]?[todayKey]?.status ?? .pending
                if status == .pending {
                    totalPendingToday += 1
                }
            }
        }

        let overallPercentage = totalScheduledAcrossAll > 0
            ? (Double(totalCompletedAcrossAll) / Double(totalScheduledAcrossAll)) * 100.0
            : 0.0

        let weeklyPoints = buildDailyPoints(
            daysCount: 7,
            habits: allVisibleHabits,
            logsByHabitId: logsByHabitId,
            scheduleHistoriesByHabitId: scheduleHistoriesByHabitId,
            lifecycleHistoriesByHabitId: lifecycleHistoriesByHabitId,
            referenceDate: today,
            timeZone: timeZone,
            useWeekdayLabels: true
        )

        let monthlyPoints = buildDailyPoints(
            daysCount: 30,
            habits: allVisibleHabits,
            logsByHabitId: logsByHabitId,
            scheduleHistoriesByHabitId: scheduleHistoriesByHabitId,
            lifecycleHistoriesByHabitId: lifecycleHistoriesByHabitId,
            referenceDate: today,
            timeZone: timeZone,
            useWeekdayLabels: false
        )

        let categoryStats = buildCategoryDistribution(
            activeHabits: activeHabits,
            logsByHabitId: logsByHabitId
        )

        return AggregatedStatistics(
            overallCompletionPercentage: overallPercentage,
            totalCompletedOccurrences: totalCompletedAcrossAll,
            totalPendingToday: totalPendingToday,
            totalSkippedOccurrences: totalSkippedAcrossAll,
            currentStreakDays: streakService.calculateCombinedCurrentStreak(
                habits: activeHabits,
                logsByHabitId: logsByHabitId,
                referenceDate: today,
                timeZone: timeZone
            ),
            longestStreak: maxLongestStreak,
            mostConsistentHabit: bestHabit,
            weeklyChartPoints: weeklyPoints,
            monthlyChartPoints: monthlyPoints,
            categoryDistribution: categoryStats
        )
    }

    private func buildDailyPoints(
        daysCount: Int,
        habits: [HabitModel],
        logsByHabitId: [String: [String: HabitLogModel]],
        scheduleHistoriesByHabitId: [String: [HabitScheduleModel]],
        lifecycleHistoriesByHabitId: [String: [HabitLifecycleEvent]],
        referenceDate: Date,
        timeZone: TimeZone,
        useWeekdayLabels: Bool
    ) -> [DailyChartPoint] {
        let startDay = DateHelper.addDays(-(daysCount - 1), to: referenceDate, timeZone: timeZone)
        let days = DateHelper.datesInRange(from: startDay, to: referenceDate, timeZone: timeZone)

        return days.map { day in
            let key = DateHelper.dateKey(for: day, timeZone: timeZone)
            var scheduled = 0
            var completed = 0

            for habit in habits {
                let schedules = scheduleHistoriesByHabitId[habit.id] ?? []
                let lifecycles = lifecycleHistoriesByHabitId[habit.id] ?? []
                if scheduleService.isHabitScheduled(
                    habit: habit,
                    on: day,
                    scheduleHistory: schedules,
                    lifecycleHistory: lifecycles,
                    timeZone: timeZone
                ) {
                    scheduled += 1
                    if logsByHabitId[habit.id]?[key]?.status == .completed {
                        completed += 1
                    }
                }
            }

            let percentage = scheduled > 0 ? (Double(completed) / Double(scheduled)) * 100.0 : 0.0
            let label = useWeekdayLabels
                ? DateHelper.shortWeekdayLabel(DateHelper.weekday(for: day, timeZone: timeZone))
                : DateHelper.shortDate(day, timeZone: timeZone)

            return DailyChartPoint(
                dateKey: key,
                date: day,
                label: label,
                completedCount: completed,
                scheduledCount: scheduled,
                completionPercentage: percentage
            )
        }
    }

    private func buildCategoryDistribution(
        activeHabits: [HabitModel],
        logsByHabitId: [String: [String: HabitLogModel]]
    ) -> [CategoryStatItem] {
        var countsByCategory: [HabitCategory: (habits: Int, completed: Int)] = [:]

        for habit in activeHabits {
            let completedCount = (logsByHabitId[habit.id] ?? [:]).values.filter { $0.status == .completed }.count
            let current = countsByCategory[habit.category] ?? (0, 0)
            countsByCategory[habit.category] = (current.habits + 1, current.completed + completedCount)
        }

        return countsByCategory.map { category, counts in
            CategoryStatItem(
                category: category,
                habitCount: counts.habits,
                completedCount: counts.completed
            )
        }
        .sorted { lhs, rhs in
            if lhs.habitCount != rhs.habitCount {
                return lhs.habitCount > rhs.habitCount
            }
            return lhs.category.displayName < rhs.category.displayName
        }
    }
}
