import Foundation
import Testing
@testable import HabitFlow

@MainActor
struct AddHabitViewModelTests {
    @Test func saveTrimsTitleAndCreatesInitialScheduleAndLifecycle() async {
        let appState = AppState()
        let habitRepo = MockHabitRepository()
        let notifService = MockNotificationService()
        let vm = AddHabitViewModel(
            appState: appState,
            authService: MockAuthService(),
            habitRepository: habitRepo,
            notificationService: notifService
        )

        vm.form.title = "   Drink Water   "
        vm.form.category = .hydration
        vm.form.frequency = .daily
        vm.form.reminderEnabled = true

        let saved = await vm.saveHabit()
        #expect(saved)
        #expect(habitRepo.createdHabits.count == 1)
        #expect(habitRepo.createdHabits.first?.title == "Drink Water")
        #expect(appState.activeHabits.count == 1)
        #expect(!vm.isSaving)
        #expect(vm.didSaveSuccessfully)

        // Reminder scheduling now runs after the save returns, so allow its task
        // to make progress before checking the best-effort side effect.
        for _ in 0..<20 {
            if notifService.scheduledHabitIds.count == 1 { break }
            await Task.yield()
        }
        #expect(notifService.scheduledHabitIds.count == 1)
    }

    @Test func repositoryFailureResetsLoadingAndKeepsTheFormOpen() async {
        let appState = AppState()
        let habitRepo = MockHabitRepository()
        habitRepo.errorToThrow = NSError(domain: "HabitFlowTests", code: -1)
        let vm = AddHabitViewModel(
            appState: appState,
            authService: MockAuthService(),
            habitRepository: habitRepo,
            notificationService: MockNotificationService()
        )
        vm.form.title = "Read"

        let saved = await vm.saveHabit()

        #expect(!saved)
        #expect(!vm.isSaving)
        #expect(!vm.didSaveSuccessfully)
        #expect(vm.errorMessage != nil)
        #expect(habitRepo.createdHabits.isEmpty)
    }

    @Test func invalidCustomFrequencyPreventsSubmission() async {
        let appState = AppState()
        let habitRepo = MockHabitRepository()
        let vm = AddHabitViewModel(
            appState: appState,
            authService: MockAuthService(),
            habitRepository: habitRepo,
            notificationService: MockNotificationService()
        )

        vm.form.title = "Guitar Practice"
        vm.form.frequency = .custom
        vm.form.selectedWeekdays = []

        let saved = await vm.saveHabit()
        #expect(!saved)
        #expect(vm.validationError != nil)
        #expect(habitRepo.createdHabits.isEmpty)
    }
}
