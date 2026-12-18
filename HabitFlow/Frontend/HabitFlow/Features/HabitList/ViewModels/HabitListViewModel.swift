import Foundation

struct HabitListItem: Identifiable, Equatable {
    var id: String { habit.id }
    let habit: HabitModel
    let currentStreak: Int
    let todayStatus: HabitStatus
    let isScheduledToday: Bool
}

@MainActor
final class HabitListViewModel: ObservableObject {
    @Published var filter = HabitFilterModel()
    @Published private(set) var items: [HabitListItem] = []
    @Published var isLoading: Bool = false
    @Published var errorMessage: String?

    private let appState: AppState
    private let authService: AuthServiceProtocol
    private let habitRepository: HabitRepositoryProtocol
    private let habitLogRepository: HabitLogRepositoryProtocol
    private let notificationService: NotificationServiceProtocol

    init(
        appState: AppState,
        authService: AuthServiceProtocol,
        habitRepository: HabitRepositoryProtocol,
        habitLogRepository: HabitLogRepositoryProtocol,
        notificationService: NotificationServiceProtocol
    ) {
        self.appState = appState
        self.authService = authService
        self.habitRepository = habitRepository
        self.habitLogRepository = habitLogRepository
        self.notificationService = notificationService
        applyFilters()
    }

    func applyFilters() {
        appState.refreshReferenceDateIfNeeded()
        let query = filter.searchText.trimmed.lowercased()
        let today = appState.todayReferenceDate

        var mapped: [HabitListItem] = appState.activeHabits.compactMap { habit in
            if !query.isEmpty && !habit.title.lowercased().contains(query) {
                return nil
            }
            if let category = filter.selectedCategory, habit.category != category {
                return nil
            }

            let isScheduled = appState.isScheduled(habit, on: today)
            let todayStatus = appState.status(for: habit, on: today)

            switch filter.statusFilter {
            case .all:
                break
            case .completedToday:
                guard isScheduled && todayStatus == .completed else { return nil }
            case .pendingToday:
                // Unscheduled habits must not be counted as Pending.
                guard isScheduled && todayStatus == .pending else { return nil }
            case .skippedToday:
                guard isScheduled && todayStatus == .skipped else { return nil }
            }

            let streak = appState.streakMetrics(for: habit).currentStreak
            return HabitListItem(
                habit: habit,
                currentStreak: streak,
                todayStatus: todayStatus,
                isScheduledToday: isScheduled
            )
        }

        switch filter.sortOption {
        case .nameAscending:
            mapped.sort { $0.habit.title.localizedCaseInsensitiveCompare($1.habit.title) == .orderedAscending }
        case .createdNewest:
            mapped.sort { $0.habit.createdAt > $1.habit.createdAt }
        case .streakHighest:
            mapped.sort {
                if $0.currentStreak != $1.currentStreak {
                    return $0.currentStreak > $1.currentStreak
                }
                return $0.habit.createdAt > $1.habit.createdAt
            }
        }

        items = mapped
    }

    func refreshFromServer() async {
        isLoading = true
        errorMessage = nil
        appState.refreshReferenceDateIfNeeded()
        applyFilters()
        isLoading = false
    }

    func updateTodayStatus(for habit: HabitModel, to status: HabitStatus) async {
        guard let userId = authService.currentUser?.uid ?? appState.currentUser?.uid else {
            errorMessage = AppError.sessionExpired.localizedDescription
            return
        }
        let today = appState.todayReferenceDate
        guard appState.isScheduled(habit, on: today) else { return }

        let timeZone = appState.activeUserTimeZone
        let dateKey = DateHelper.dateKey(for: today, timeZone: timeZone)
        let log = HabitLogModel(
            habitId: habit.id,
            dateKey: dateKey,
            status: status,
            scheduledDate: DateHelper.startOfDay(for: today, timeZone: timeZone),
            completedAt: status == .completed ? Date() : nil,
            updatedAt: Date()
        )

        var logs = appState.logsByHabitId[habit.id] ?? [:]
        let previous = logs[dateKey]
        logs[dateKey] = log
        appState.logsByHabitId[habit.id] = logs
        applyFilters()

        do {
            try await habitLogRepository.upsertLog(userId: userId, log: log)
        } catch {
            var reverted = appState.logsByHabitId[habit.id] ?? [:]
            if let previous {
                reverted[dateKey] = previous
            } else {
                reverted.removeValue(forKey: dateKey)
            }
            appState.logsByHabitId[habit.id] = reverted
            applyFilters()
            errorMessage = (error as? AppError)?.localizedDescription ?? error.localizedDescription
        }
    }

    func archiveHabit(_ habit: HabitModel) async {
        guard let userId = authService.currentUser?.uid ?? appState.currentUser?.uid else { return }
        errorMessage = nil
        let archiveDate = Date()

        do {
            try await habitRepository.archiveHabit(userId: userId, habitId: habit.id, archivedAt: archiveDate)
            await notificationService.cancelReminders(forHabitId: habit.id, userId: userId)
            if let idx = appState.allHabits.firstIndex(where: { $0.id == habit.id }) {
                appState.allHabits[idx].isArchived = true
                appState.allHabits[idx].archivedAt = archiveDate
            }
            applyFilters()
        } catch {
            errorMessage = (error as? AppError)?.localizedDescription ?? error.localizedDescription
        }
    }

    func deleteHabitPermanently(_ habit: HabitModel) async {
        guard let userId = authService.currentUser?.uid ?? appState.currentUser?.uid else { return }
        errorMessage = nil
        appState.pendingDeletionHabitIds.insert(habit.id)
        applyFilters()

        do {
            await notificationService.cancelReminders(forHabitId: habit.id, userId: userId)
            try await habitRepository.deleteHabitPermanently(userId: userId, habitId: habit.id)
            appState.allHabits.removeAll { $0.id == habit.id }
            appState.logsByHabitId.removeValue(forKey: habit.id)
            appState.scheduleHistoriesByHabitId.removeValue(forKey: habit.id)
            appState.lifecycleHistoriesByHabitId.removeValue(forKey: habit.id)
        } catch {
            errorMessage = (error as? AppError)?.localizedDescription ?? error.localizedDescription
        }

        appState.pendingDeletionHabitIds.remove(habit.id)
        applyFilters()
    }
}
