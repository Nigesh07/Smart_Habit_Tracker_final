import Foundation

@MainActor
final class DashboardViewModel: ObservableObject {
    @Published private(set) var model: DashboardModel
    @Published var errorMessage: String?
    @Published var updatingHabitIds: Set<String> = []

    private let appState: AppState
    private let authService: AuthServiceProtocol
    private let habitLogRepository: HabitLogRepositoryProtocol

    init(
        appState: AppState,
        authService: AuthServiceProtocol,
        habitLogRepository: HabitLogRepositoryProtocol
    ) {
        self.appState = appState
        self.authService = authService
        self.habitLogRepository = habitLogRepository
        self.model = Self.buildModel(from: appState)
    }

    func refresh() {
        appState.refreshReferenceDateIfNeeded()
        model = Self.buildModel(from: appState)
    }

    func updateTodayStatus(for habit: HabitModel, to status: HabitStatus) async {
        guard let userId = authService.currentUser?.uid ?? appState.currentUser?.uid else {
            errorMessage = AppError.sessionExpired.localizedDescription
            return
        }
        guard !habit.deletionPending, !appState.pendingDeletionHabitIds.contains(habit.id) else {
            return
        }

        let referenceDate = appState.todayReferenceDate
        let timeZone = appState.activeUserTimeZone
        guard appState.isScheduled(habit, on: referenceDate) else { return }

        let dateKey = DateHelper.dateKey(for: referenceDate, timeZone: timeZone)
        let scheduledDay = DateHelper.startOfDay(for: referenceDate, timeZone: timeZone)
        let log = HabitLogModel(
            habitId: habit.id,
            dateKey: dateKey,
            status: status,
            scheduledDate: scheduledDay,
            completedAt: status == .completed ? Date() : nil,
            updatedAt: Date()
        )

        updatingHabitIds.insert(habit.id)
        errorMessage = nil

        let previousLog = appState.logsByHabitId[habit.id]?[dateKey]
        var habitLogs = appState.logsByHabitId[habit.id] ?? [:]
        habitLogs[dateKey] = log
        appState.logsByHabitId[habit.id] = habitLogs
        refresh()

        do {
            try await habitLogRepository.upsertLog(userId: userId, log: log)
        } catch {
            var reverted = appState.logsByHabitId[habit.id] ?? [:]
            if let previousLog {
                reverted[dateKey] = previousLog
            } else {
                reverted.removeValue(forKey: dateKey)
            }
            appState.logsByHabitId[habit.id] = reverted
            refresh()
            errorMessage = (error as? AppError)?.localizedDescription ?? error.localizedDescription
        }

        updatingHabitIds.remove(habit.id)
    }

    static func buildModel(from appState: AppState) -> DashboardModel {
        let timeZone = appState.activeUserTimeZone
        let today = appState.todayReferenceDate
        let userName = appState.currentUser?.name.trimmed.isEmpty == false
            ? (appState.currentUser?.name ?? "Friend")
            : "Friend"

        var scheduledItems: [TodayHabitItem] = []
        var completed = 0
        var pending = 0
        var skipped = 0
        var longestStreak = 0

        for habit in appState.activeHabits {
            let metrics = appState.streakMetrics(for: habit)
            longestStreak = max(longestStreak, metrics.longestStreak)

            guard appState.isScheduled(habit, on: today) else {
                continue
            }

            let status = appState.status(for: habit, on: today)
            switch status {
            case .completed: completed += 1
            case .pending: pending += 1
            case .skipped: skipped += 1
            }

            scheduledItems.append(
                TodayHabitItem(
                    habit: habit,
                    status: status,
                    currentStreak: metrics.currentStreak
                )
            )
        }

        let totalScheduled = scheduledItems.count
        let percentage = totalScheduled > 0
            ? (Double(completed) / Double(totalScheduled)) * 100.0
            : 0.0

        let weekDays = DateHelper.datesInRange(
            from: DateHelper.addDays(-6, to: today, timeZone: timeZone),
            to: today,
            timeZone: timeZone
        )
        var weeklyCompletedCount = 0
        var weeklyScheduledCount = 0
        let weeklyCompletionValues = weekDays.map { day -> Double in
            var scheduledCount = 0
            var completedCount = 0
            for habit in appState.activeHabits where appState.isScheduled(habit, on: day) {
                scheduledCount += 1
                if appState.status(for: habit, on: day) == .completed {
                    completedCount += 1
                }
            }
            weeklyScheduledCount += scheduledCount
            weeklyCompletedCount += completedCount
            return scheduledCount > 0 ? Double(completedCount) / Double(scheduledCount) : 0
        }
        let weeklyCompletionPercentage = weeklyScheduledCount > 0
            ? Double(weeklyCompletedCount) / Double(weeklyScheduledCount) * 100
            : 0

        let motivational = motivationalMessage(
            totalScheduled: totalScheduled,
            completed: completed,
            percentage: percentage
        )

        return DashboardModel(
            greeting: DateHelper.greeting(for: today, timeZone: timeZone),
            userName: userName,
            formattedDate: DateHelper.displayDate(today, timeZone: timeZone),
            motivationalMessage: motivational,
            totalScheduledToday: totalScheduled,
            completedToday: completed,
            pendingToday: pending,
            skippedToday: skipped,
            completionPercentage: percentage,
            currentStreakDays: StreakCalculationService().calculateCombinedCurrentStreak(
                habits: appState.allHabits,
                logsByHabitId: appState.logsByHabitId,
                referenceDate: today,
                timeZone: timeZone
            ),
            longestStreak: longestStreak,
            weeklyCompletionPercentage: weeklyCompletionPercentage,
            weeklyCompletedCount: weeklyCompletedCount,
            weeklyScheduledCount: weeklyScheduledCount,
            weeklyCompletionValues: weeklyCompletionValues,
            weeklyDayLabels: weekDays.map { DateHelper.shortWeekdayLabel(DateHelper.weekday(for: $0, timeZone: timeZone)) },
            todayHabits: scheduledItems
        )
    }

    private static func motivationalMessage(
        totalScheduled: Int,
        completed: Int,
        percentage: Double
    ) -> String {
        if totalScheduled == 0 {
            return "No routines scheduled today. Add a habit or enjoy your rest day!"
        }
        if completed == totalScheduled {
            return "All daily habits completed! Amazing consistency today."
        }
        if percentage >= 50 {
            return "Great momentum! Keep going to finish today strong."
        }
        if completed > 0 {
            return "You've started your day right. One step at a time!"
        }
        return "Small daily actions build remarkable long-term results."
    }
}
