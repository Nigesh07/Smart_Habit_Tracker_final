import Foundation

@MainActor
final class ArchivedHabitsViewModel: ObservableObject {
    @Published private(set) var archivedHabits: [HabitModel] = []
    @Published var busyHabitIds: Set<String> = []
    @Published var errorMessage: String?

    private let appState: AppState
    private let authService: AuthServiceProtocol
    private let habitRepository: HabitRepositoryProtocol
    private let notificationService: NotificationServiceProtocol

    init(
        appState: AppState,
        authService: AuthServiceProtocol,
        habitRepository: HabitRepositoryProtocol,
        notificationService: NotificationServiceProtocol
    ) {
        self.appState = appState
        self.authService = authService
        self.habitRepository = habitRepository
        self.notificationService = notificationService
        refresh()
    }

    func refresh() {
        archivedHabits = appState.archivedHabits.sorted {
            ($0.archivedAt ?? $0.updatedAt) > ($1.archivedAt ?? $1.updatedAt)
        }
    }

    func restoreHabit(_ habit: HabitModel) async {
        guard let userId = authService.currentUser?.uid ?? appState.currentUser?.uid else {
            errorMessage = AppError.sessionExpired.localizedDescription
            return
        }
        guard !busyHabitIds.contains(habit.id) else { return }

        busyHabitIds.insert(habit.id)
        errorMessage = nil
        defer { busyHabitIds.remove(habit.id) }

        let now = Date()
        do {
            try await habitRepository.restoreHabit(userId: userId, habitId: habit.id, restoredAt: now)
            if let idx = appState.allHabits.firstIndex(where: { $0.id == habit.id }) {
                appState.allHabits[idx].isArchived = false
                appState.allHabits[idx].archivedAt = nil
                appState.allHabits[idx].updatedAt = now
                let restoredHabit = appState.allHabits[idx]
                if restoredHabit.reminderEnabled {
                    await notificationService.scheduleReminders(
                        for: restoredHabit,
                        userId: userId,
                        privacyMode: appState.privacyNotificationContent
                    )
                }
            }
            var lifecycle = appState.lifecycleHistoriesByHabitId[habit.id] ?? []
            lifecycle.append(HabitLifecycleEvent(eventType: .restored, effectiveDate: now))
            appState.lifecycleHistoriesByHabitId[habit.id] = lifecycle
            refresh()
        } catch {
            errorMessage = (error as? AppError)?.localizedDescription ?? error.localizedDescription
        }
    }

    func deletePermanently(_ habit: HabitModel) async {
        guard let userId = authService.currentUser?.uid ?? appState.currentUser?.uid else {
            errorMessage = AppError.sessionExpired.localizedDescription
            return
        }
        guard !busyHabitIds.contains(habit.id) else { return }

        busyHabitIds.insert(habit.id)
        appState.pendingDeletionHabitIds.insert(habit.id)
        errorMessage = nil
        defer {
            busyHabitIds.remove(habit.id)
            appState.pendingDeletionHabitIds.remove(habit.id)
        }

        do {
            await notificationService.cancelReminders(forHabitId: habit.id, userId: userId)
            try await habitRepository.deleteHabitPermanently(userId: userId, habitId: habit.id)
            appState.allHabits.removeAll { $0.id == habit.id }
            appState.logsByHabitId.removeValue(forKey: habit.id)
            appState.scheduleHistoriesByHabitId.removeValue(forKey: habit.id)
            appState.lifecycleHistoriesByHabitId.removeValue(forKey: habit.id)
            refresh()
        } catch {
            errorMessage = (error as? AppError)?.localizedDescription ?? error.localizedDescription
        }
    }
}
