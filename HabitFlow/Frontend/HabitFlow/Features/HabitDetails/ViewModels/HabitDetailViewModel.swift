import Foundation

@MainActor
final class HabitDetailViewModel: ObservableObject {
    @Published private(set) var metricsModel: HabitMetricsModel?
    @Published var isLoadingOlderLogs: Bool = false
    @Published var hasMoreOlderLogs: Bool = false
    @Published var isPerformingAction: Bool = false
    @Published var errorMessage: String?
    @Published var didDeleteHabit: Bool = false

    let habitId: String
    private let appState: AppState
    private let authService: AuthServiceProtocol
    private let habitRepository: HabitRepositoryProtocol
    private let habitLogRepository: HabitLogRepositoryProtocol
    private let notificationService: NotificationServiceProtocol
    private var oldestLoadedDateKey: String?

    init(
        habitId: String,
        appState: AppState,
        authService: AuthServiceProtocol,
        habitRepository: HabitRepositoryProtocol,
        habitLogRepository: HabitLogRepositoryProtocol,
        notificationService: NotificationServiceProtocol
    ) {
        self.habitId = habitId
        self.appState = appState
        self.authService = authService
        self.habitRepository = habitRepository
        self.habitLogRepository = habitLogRepository
        self.notificationService = notificationService
        refresh()
    }

    func refresh() {
        appState.refreshReferenceDateIfNeeded()
        guard let habit = appState.habit(withId: habitId) else {
            metricsModel = nil
            return
        }

        let timeZone = appState.activeUserTimeZone
        let today = DateHelper.startOfDay(for: appState.todayReferenceDate, timeZone: timeZone)
        let schedules = appState.scheduleHistoriesByHabitId[habit.id] ?? []
        let lifecycles = appState.lifecycleHistoriesByHabitId[habit.id] ?? []
        let logs = appState.logsByHabitId[habit.id] ?? [:]

        let streakMetrics = appState.streakMetrics(for: habit)
        let isScheduledToday = appState.isScheduled(habit, on: today)
        let todayStatus = appState.status(for: habit, on: today)

        // Weekly chart points (last 7 days)
        let weekStart = DateHelper.addDays(-6, to: today, timeZone: timeZone)
        let weekDays = DateHelper.datesInRange(from: weekStart, to: today, timeZone: timeZone)
        let weeklyPoints: [DailyChartPoint] = weekDays.map { day in
            let key = DateHelper.dateKey(for: day, timeZone: timeZone)
            let scheduled = appState.isScheduled(habit, on: day)
            let completed = scheduled && logs[key]?.status == .completed
            let label = DateHelper.shortWeekdayLabel(DateHelper.weekday(for: day, timeZone: timeZone))
            return DailyChartPoint(
                dateKey: key,
                date: day,
                label: label,
                completedCount: completed ? 1 : 0,
                scheduledCount: scheduled ? 1 : 0,
                completionPercentage: scheduled ? (completed ? 100.0 : 0.0) : 0.0
            )
        }

        // Calendar visualization (last 28 days including today)
        let calStart = DateHelper.addDays(-27, to: today, timeZone: timeZone)
        let calDays = DateHelper.datesInRange(from: calStart, to: today, timeZone: timeZone)
        let calendar = DateHelper.gregorianCalendar(timeZone: timeZone)
        let calendarStatuses: [CalendarDayStatus] = calDays.map { day in
            let key = DateHelper.dateKey(for: day, timeZone: timeZone)
            let scheduled = appState.isScheduled(habit, on: day)
            let loggedStatus = logs[key]?.status
            let isMissed = scheduled && day < today && (loggedStatus == nil || loggedStatus == .pending)
            return CalendarDayStatus(
                date: day,
                dateKey: key,
                dayNumber: calendar.component(.day, from: day),
                isScheduled: scheduled,
                isFuture: day > today,
                status: scheduled ? (loggedStatus ?? .pending) : nil,
                isMissed: isMissed
            )
        }

        // History entries (newest first from startDate up to today, capped to loaded days)
        let historyStart = max(DateHelper.startOfDay(for: habit.startDate, timeZone: timeZone), DateHelper.addDays(-60, to: today, timeZone: timeZone))
        let historyDays = DateHelper.datesInRange(from: historyStart, to: today, timeZone: timeZone).reversed()
        let historyEntries: [HabitHistoryEntry] = historyDays.compactMap { day in
            let scheduled = HabitScheduleService().isHabitScheduled(
                habit: habit,
                on: day,
                scheduleHistory: schedules,
                lifecycleHistory: lifecycles,
                timeZone: timeZone
            )
            let key = DateHelper.dateKey(for: day, timeZone: timeZone)
            let log = logs[key]
            guard scheduled || log != nil else { return nil }
            let status = log?.status ?? (scheduled ? .pending : nil)
            let isMissed = scheduled && day < today && (log == nil || log?.status == .pending)
            return HabitHistoryEntry(
                dateKey: key,
                date: day,
                status: status,
                isScheduled: scheduled,
                isMissed: isMissed
            )
        }

        metricsModel = HabitMetricsModel(
            habit: habit,
            streakMetrics: streakMetrics,
            isScheduledToday: isScheduledToday,
            todayStatus: todayStatus,
            weeklyChartPoints: weeklyPoints,
            calendarDays: calendarStatuses,
            historyEntries: historyEntries
        )

        if oldestLoadedDateKey == nil {
            let sortedKeys = logs.keys.sorted()
            oldestLoadedDateKey = sortedKeys.first
            hasMoreOlderLogs = !sortedKeys.isEmpty
        }
    }

    func updateTodayStatus(to status: HabitStatus) async {
        guard let habit = metricsModel?.habit,
              let userId = authService.currentUser?.uid ?? appState.currentUser?.uid else {
            return
        }
        let today = appState.todayReferenceDate
        guard appState.isScheduled(habit, on: today) else { return }

        let timeZone = appState.activeUserTimeZone
        let key = DateHelper.dateKey(for: today, timeZone: timeZone)
        let log = HabitLogModel(
            habitId: habit.id,
            dateKey: key,
            status: status,
            scheduledDate: DateHelper.startOfDay(for: today, timeZone: timeZone),
            completedAt: status == .completed ? Date() : nil,
            updatedAt: Date()
        )

        var existing = appState.logsByHabitId[habit.id] ?? [:]
        let previous = existing[key]
        existing[key] = log
        appState.logsByHabitId[habit.id] = existing
        refresh()

        do {
            try await habitLogRepository.upsertLog(userId: userId, log: log)
        } catch {
            var reverted = appState.logsByHabitId[habit.id] ?? [:]
            if let previous {
                reverted[key] = previous
            } else {
                reverted.removeValue(forKey: key)
            }
            appState.logsByHabitId[habit.id] = reverted
            refresh()
            errorMessage = (error as? AppError)?.localizedDescription ?? error.localizedDescription
        }
    }

    func loadOlderHistory() async {
        guard !isLoadingOlderLogs,
              let habit = metricsModel?.habit,
              let userId = authService.currentUser?.uid ?? appState.currentUser?.uid else {
            return
        }
        isLoadingOlderLogs = true
        defer { isLoadingOlderLogs = false }

        do {
            let page = try await habitLogRepository.fetchLogsPage(
                userId: userId,
                habitId: habit.id,
                pageSize: AppConfig.historyPageSize,
                beforeDateKey: oldestLoadedDateKey
            )
            var currentLogs = appState.logsByHabitId[habit.id] ?? [:]
            for log in page.logs {
                currentLogs[log.dateKey] = log
            }
            appState.logsByHabitId[habit.id] = currentLogs
            oldestLoadedDateKey = page.lastDateKey
            hasMoreOlderLogs = page.hasMore
            refresh()
        } catch {
            errorMessage = (error as? AppError)?.localizedDescription ?? error.localizedDescription
        }
    }

    func archiveHabit() async -> Bool {
        guard let habit = metricsModel?.habit,
              let userId = authService.currentUser?.uid ?? appState.currentUser?.uid,
              !isPerformingAction else {
            return false
        }

        isPerformingAction = true
        errorMessage = nil
        defer { isPerformingAction = false }

        let now = Date()
        do {
            try await habitRepository.archiveHabit(userId: userId, habitId: habit.id, archivedAt: now)
            await notificationService.cancelReminders(forHabitId: habit.id, userId: userId)
            if let idx = appState.allHabits.firstIndex(where: { $0.id == habit.id }) {
                appState.allHabits[idx].isArchived = true
                appState.allHabits[idx].archivedAt = now
            }
            return true
        } catch {
            errorMessage = (error as? AppError)?.localizedDescription ?? error.localizedDescription
            return false
        }
    }

    func deleteHabitPermanently() async -> Bool {
        guard let habit = metricsModel?.habit,
              let userId = authService.currentUser?.uid ?? appState.currentUser?.uid,
              !isPerformingAction else {
            return false
        }

        isPerformingAction = true
        errorMessage = nil
        appState.pendingDeletionHabitIds.insert(habit.id)
        defer {
            isPerformingAction = false
            appState.pendingDeletionHabitIds.remove(habit.id)
        }

        do {
            await notificationService.cancelReminders(forHabitId: habit.id, userId: userId)
            try await habitRepository.deleteHabitPermanently(userId: userId, habitId: habit.id)
            appState.allHabits.removeAll { $0.id == habit.id }
            appState.logsByHabitId.removeValue(forKey: habit.id)
            appState.scheduleHistoriesByHabitId.removeValue(forKey: habit.id)
            appState.lifecycleHistoriesByHabitId.removeValue(forKey: habit.id)
            didDeleteHabit = true
            return true
        } catch {
            errorMessage = (error as? AppError)?.localizedDescription ?? error.localizedDescription
            return false
        }
    }
}
