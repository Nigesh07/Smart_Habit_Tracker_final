import Foundation
import Testing
@testable import HabitFlow

@MainActor
struct DashboardViewModelTests {
    @Test func zeroScheduledHabitsShowsZeroPercent() {
        let appState = AppState()
        appState.currentUser = UserModel(uid: "u1", name: "Alex", email: "alex@test.com")
        let vm = DashboardViewModel(
            appState: appState,
            authService: MockAuthService(),
            habitLogRepository: MockHabitLogRepository()
        )
        #expect(vm.model.totalScheduledToday == 0)
        #expect(vm.model.completionPercentage == 0.0)
    }

    @Test func combinedCurrentStreakCountsDaysOnceAcrossMultipleHabits() {
        let appState = AppState()
        appState.currentUser = UserModel(uid: "u1", name: "Alex", email: "alex@test.com")
        let today = DateHelper.startOfDay(for: Date())
        let yesterday = DateHelper.addDays(-1, to: today)
        let twoDaysAgo = DateHelper.addDays(-2, to: today)
        appState.todayReferenceDate = today

        let h1 = HabitModel(id: "h1", userId: "u1", title: "Run", category: .fitness, frequency: .daily, startDate: twoDaysAgo)
        let h2 = HabitModel(id: "h2", userId: "u1", title: "Read", category: .reading, frequency: .daily, startDate: today)
        appState.allHabits = [h1, h2]

        func completedLog(habitId: String, day: Date) -> HabitLogModel {
            HabitLogModel(
                habitId: habitId,
                dateKey: DateHelper.dateKey(for: day),
                status: .completed,
                scheduledDate: day,
                completedAt: day,
                updatedAt: day
            )
        }

        appState.logsByHabitId = [
            "h1": [
                DateHelper.dateKey(for: today): completedLog(habitId: "h1", day: today),
                DateHelper.dateKey(for: yesterday): completedLog(habitId: "h1", day: yesterday),
                DateHelper.dateKey(for: twoDaysAgo): completedLog(habitId: "h1", day: twoDaysAgo)
            ],
            "h2": [
                DateHelper.dateKey(for: today): completedLog(habitId: "h2", day: today)
            ]
        ]

        let vm = DashboardViewModel(
            appState: appState,
            authService: MockAuthService(),
            habitLogRepository: MockHabitLogRepository()
        )

        #expect(vm.model.currentStreakDays == 3)
    }

    @Test func completionRateUpdatesWithStatusChangesAndArchives() async {
        let appState = AppState()
        appState.currentUser = UserModel(uid: "u1", name: "Alex", email: "alex@test.com")
        let today = DateHelper.startOfDay(for: Date())
        appState.todayReferenceDate = today

        let h1 = HabitModel(id: "h1", userId: "u1", title: "Run", category: .fitness, frequency: .daily, startDate: today)
        let h2 = HabitModel(id: "h2", userId: "u1", title: "Read", category: .reading, frequency: .daily, startDate: today)
        appState.allHabits = [h1, h2]

        let vm = DashboardViewModel(
            appState: appState,
            authService: MockAuthService(),
            habitLogRepository: MockHabitLogRepository()
        )

        #expect(vm.model.totalScheduledToday == 2)
        #expect(vm.model.pendingToday == 2)
        #expect(vm.model.completionPercentage == 0.0)

        await vm.updateTodayStatus(for: h1, to: .completed)
        #expect(vm.model.completedToday == 1)
        #expect(vm.model.pendingToday == 1)
        #expect(vm.model.completionPercentage == 50.0)

        // Archiving h2 should make h1 100% of remaining scheduled habits
        appState.allHabits[1].isArchived = true
        appState.allHabits[1].archivedAt = today
        vm.refresh()
        #expect(vm.model.totalScheduledToday == 1)
        #expect(vm.model.completionPercentage == 100.0)
    }
}
