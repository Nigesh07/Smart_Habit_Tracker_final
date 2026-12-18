import Foundation

@MainActor
final class EditHabitViewModel: ObservableObject {
    @Published var form: HabitFormModel
    @Published var validationError: String?
    @Published var errorMessage: String?
    @Published var isSaving: Bool = false

    private let originalHabit: HabitModel
    private let appState: AppState
    private let authService: AuthServiceProtocol
    private let habitRepository: HabitRepositoryProtocol
    private let notificationService: NotificationServiceProtocol

    init(
        habit: HabitModel,
        appState: AppState,
        authService: AuthServiceProtocol,
        habitRepository: HabitRepositoryProtocol,
        notificationService: NotificationServiceProtocol
    ) {
        self.originalHabit = habit
        self.form = HabitFormModel(from: habit)
        self.appState = appState
        self.authService = authService
        self.habitRepository = habitRepository
        self.notificationService = notificationService
    }

    @discardableResult
    func saveChanges() async -> Bool {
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
        guard !originalHabit.deletionPending, !appState.pendingDeletionHabitIds.contains(originalHabit.id) else {
            errorMessage = "This habit is currently being deleted."
            return false
        }

        isSaving = true
        defer { isSaving = false }

        let updatedWeekdays = form.frequency.effectiveWeekdays(customWeekdays: form.selectedWeekdays)
        let scheduleChanged = form.frequency != originalHabit.frequency || updatedWeekdays != originalHabit.effectiveWeekdays

        let now = Date()
        var updatedHabit = originalHabit
        updatedHabit.title = form.title.trimmed
        updatedHabit.category = form.category
        updatedHabit.frequency = form.frequency
        updatedHabit.selectedWeekdays = updatedWeekdays
        updatedHabit.reminderEnabled = form.reminderEnabled
        updatedHabit.reminderHour = form.reminderHour
        updatedHabit.reminderMinute = form.reminderMinute
        updatedHabit.notes = form.notes.trimmed
        updatedHabit.updatedAt = now

        let newSchedule: HabitScheduleModel? = scheduleChanged
            ? HabitScheduleModel(
                frequency: updatedHabit.frequency,
                selectedWeekdays: updatedWeekdays,
                effectiveDate: DateHelper.startOfDay(for: now, timeZone: appState.activeUserTimeZone)
            )
            : nil

        do {
            try await habitRepository.updateHabit(updatedHabit, newScheduleIfChanged: newSchedule)

            if let idx = appState.allHabits.firstIndex(where: { $0.id == updatedHabit.id }) {
                appState.allHabits[idx] = updatedHabit
            }
            if let newSchedule {
                var history = appState.scheduleHistoriesByHabitId[updatedHabit.id] ?? []
                history.append(newSchedule)
                appState.scheduleHistoriesByHabitId[updatedHabit.id] = history
            }

            // Do not hold the editor open while notification work completes.
            let privacyMode = appState.privacyNotificationContent
            Task { [notificationService] in
                await notificationService.cancelReminders(forHabitId: updatedHabit.id, userId: userId)
                if updatedHabit.reminderEnabled && !updatedHabit.isArchived {
                    _ = await notificationService.requestPermission()
                    await notificationService.scheduleReminders(
                        for: updatedHabit,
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
            errorMessage = AppError.habitUpdateFailed.localizedDescription
            return false
        }
    }
}
