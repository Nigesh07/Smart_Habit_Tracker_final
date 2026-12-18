import Foundation

struct HabitStreakMetrics: Equatable {
    let currentStreak: Int
    let longestStreak: Int
    let totalCompleted: Int
    let totalSkipped: Int
    let missedScheduled: Int
    let totalScheduledUpToToday: Int
    let overallCompletionRate: Double
    let weeklyCompletionRate: Double
    let monthlyCompletionRate: Double
}

final class StreakCalculationService {
    private let scheduleService: HabitScheduleService

    init(scheduleService: HabitScheduleService = HabitScheduleService()) {
        self.scheduleService = scheduleService
    }

    /// Counts consecutive calendar days with at least one completed active habit.
    /// Multiple completed habits on the same day still contribute only one day.
    func calculateCombinedCurrentStreak(
        habits: [HabitModel],
        logsByHabitId: [String: [String: HabitLogModel]],
        referenceDate: Date,
        timeZone: TimeZone
    ) -> Int {
        let activeHabitIds = Set(habits
            .filter { !$0.isArchived && !$0.deletionPending }
            .map(\.id))
        let completedDateKeys = Set(logsByHabitId
            .filter { activeHabitIds.contains($0.key) }
            .flatMap { $0.value.values }
            .filter { $0.status == .completed }
            .map(\.dateKey))

        let today = DateHelper.startOfDay(for: referenceDate, timeZone: timeZone)
        var day = today
        if !completedDateKeys.contains(DateHelper.dateKey(for: day, timeZone: timeZone)) {
            day = DateHelper.addDays(-1, to: day, timeZone: timeZone)
        }

        var streakDays = 0
        while completedDateKeys.contains(DateHelper.dateKey(for: day, timeZone: timeZone)) {
            streakDays += 1
            day = DateHelper.addDays(-1, to: day, timeZone: timeZone)
        }
        return streakDays
    }

    func calculateMetrics(
        for habit: HabitModel,
        logsByDateKey: [String: HabitLogModel],
        scheduleHistory: [HabitScheduleModel] = [],
        lifecycleHistory: [HabitLifecycleEvent] = [],
        referenceDate: Date = Date(),
        timeZone: TimeZone = .current
    ) -> HabitStreakMetrics {
        let today = DateHelper.startOfDay(for: referenceDate, timeZone: timeZone)
        let startDay = DateHelper.startOfDay(for: habit.startDate, timeZone: timeZone)

        guard startDay <= today else {
            return HabitStreakMetrics(
                currentStreak: 0,
                longestStreak: 0,
                totalCompleted: 0,
                totalSkipped: 0,
                missedScheduled: 0,
                totalScheduledUpToToday: 0,
                overallCompletionRate: 0,
                weeklyCompletionRate: 0,
                monthlyCompletionRate: 0
            )
        }

        let allDays = DateHelper.datesInRange(from: startDay, to: today, timeZone: timeZone)
        let weekStart = DateHelper.addDays(-6, to: today, timeZone: timeZone)
        let monthStart = DateHelper.addDays(-29, to: today, timeZone: timeZone)

        var runningStreak = 0
        var longestStreak = 0
        var totalCompleted = 0
        var totalSkipped = 0
        var missedScheduled = 0
        var totalScheduled = 0

        var weeklyScheduled = 0
        var weeklyCompleted = 0
        var monthlyScheduled = 0
        var monthlyCompleted = 0

        for day in allDays {
            let scheduled = scheduleService.isHabitScheduled(
                habit: habit,
                on: day,
                scheduleHistory: scheduleHistory,
                lifecycleHistory: lifecycleHistory,
                timeZone: timeZone
            )

            guard scheduled else {
                // Unscheduled and archived days do not break streaks or count as missed.
                continue
            }

            totalScheduled += 1
            if day >= weekStart { weeklyScheduled += 1 }
            if day >= monthStart { monthlyScheduled += 1 }

            let key = DateHelper.dateKey(for: day, timeZone: timeZone)
            let status = logsByDateKey[key]?.status ?? .pending

            switch status {
            case .completed:
                totalCompleted += 1
                if day >= weekStart { weeklyCompleted += 1 }
                if day >= monthStart { monthlyCompleted += 1 }
                runningStreak += 1
                longestStreak = max(longestStreak, runningStreak)

            case .skipped:
                totalSkipped += 1
                runningStreak = 0

            case .pending:
                if day < today {
                    missedScheduled += 1
                    runningStreak = 0
                }
                // Today's pending occurrence does not break an existing streak before day ends.
            }
        }

        let overallRate = totalScheduled > 0
            ? (Double(totalCompleted) / Double(totalScheduled)) * 100.0
            : 0.0
        let weeklyRate = weeklyScheduled > 0
            ? (Double(weeklyCompleted) / Double(weeklyScheduled)) * 100.0
            : 0.0
        let monthlyRate = monthlyScheduled > 0
            ? (Double(monthlyCompleted) / Double(monthlyScheduled)) * 100.0
            : 0.0

        return HabitStreakMetrics(
            currentStreak: runningStreak,
            longestStreak: longestStreak,
            totalCompleted: totalCompleted,
            totalSkipped: totalSkipped,
            missedScheduled: missedScheduled,
            totalScheduledUpToToday: totalScheduled,
            overallCompletionRate: overallRate,
            weeklyCompletionRate: weeklyRate,
            monthlyCompletionRate: monthlyRate
        )
    }
}
