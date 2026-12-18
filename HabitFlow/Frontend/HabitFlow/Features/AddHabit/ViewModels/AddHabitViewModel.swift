import Foundation

@MainActor
final class AddHabitViewModel: ObservableObject {
    @Published var form = HabitFormModel()
    @Published var validationError: String?
    @Published var errorMessage: String?
    @Published var isSaving: Bool = false
    @Published var didSaveSuccessfully: Bool = false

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
    }

    @discardableResult
    func saveHabit() async -> Bool {
        guard !isSaving else { return false }

        validationError = form.validate()
        errorMessage = nil
        guard validationError == nil else {
            return false
        }

        guard let userId = authService.currentUser?.uid ?? appState.currentUser?.uid else {
            errorMessage = AppError.sessionExpired.localizedDescription
            return false
        }

        isSaving = true
        defer { isSaving = false }

        let now = Date()
        let timeZone = appState.activeUserTimeZone
        let normalizedStartDate = DateHelper.startOfDay(for: form.startDate, timeZone: timeZone)
        let habitId = UUID().uuidString

        let habit = HabitModel(
            id: habitId,
            userId: userId,
            title: form.title.trimmed,
            category: form.category,
            frequency: form.frequency,
            selectedWeekdays: form.frequency.effectiveWeekdays(customWeekdays: form.selectedWeekdays),
            startDate: normalizedStartDate,
            reminderEnabled: form.reminderEnabled,
            reminderHour: form.reminderHour,
            reminderMinute: form.reminderMinute,
            notes: form.notes.trimmed,
            isArchived: false,
            archivedAt: nil,
            deletionPending: false,
            createdAt: now,
            updatedAt: now
        )

        let initialSchedule = HabitScheduleModel(
            frequency: habit.frequency,
            selectedWeekdays: habit.effectiveWeekdays,
            effectiveDate: normalizedStartDate
        )

        let initialLifecycle = HabitLifecycleEvent(
            eventType: .created,
            effectiveDate: normalizedStartDate
        )

        do {
            try habitRepository.enqueueHabitCreation(
                habit,
                initialSchedule: initialSchedule,
                initialLifecycleEvent: initialLifecycle
            ) { [appState] result in
                guard case .failure(let error) = result else { return }
                Task { @MainActor in
                    appState.allHabits.removeAll { $0.id == habit.id }
                    appState.scheduleHistoriesByHabitId.removeValue(forKey: habit.id)
                    appState.lifecycleHistoriesByHabitId.removeValue(forKey: habit.id)
                    appState.syncStatus = .error(error)
                }
            }

            // Firestore applies queued writes to its local cache immediately.
            // Reflect that local state so the form can close while server sync continues.
            if !appState.allHabits.contains(where: { $0.id == habit.id }) {
                appState.allHabits.append(habit)
            }
            appState.scheduleHistoriesByHabitId[habit.id] = [initialSchedule]
            appState.lifecycleHistoriesByHabitId[habit.id] = [initialLifecycle]

            didSaveSuccessfully = true

            // Notification permission and scheduling are best-effort follow-up work.
            // They must not keep a successfully-created habit's Save button spinning.
            if habit.reminderEnabled {
                let privacyMode = appState.privacyNotificationContent
                Task { [notificationService] in
                    _ = await notificationService.requestPermission()
                    await notificationService.scheduleReminders(
                        for: habit,
                        userId: userId,
                        privacyMode: privacyMode
                    )
                }
            }

            return true
        } catch let error as AppError {
            errorMessage = error.localizedDescription
            return false
        } catch {
            errorMessage = AppError.habitCreationFailed.localizedDescription
            return false
        }
    }
}
