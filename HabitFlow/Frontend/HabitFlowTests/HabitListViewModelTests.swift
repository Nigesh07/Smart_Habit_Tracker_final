import Foundation
import Testing
@testable import HabitFlow

@MainActor
struct HabitListViewModelTests {
    @Test func searchCategoryStatusAndSortingFilters() {
        let appState = AppState()
        let today = DateHelper.startOfDay(for: Date())
        appState.todayReferenceDate = today
        let todayWeekday = DateHelper.weekday(for: today)
        let otherWeekday = todayWeekday == 1 ? 2 : 1

        let h1 = HabitModel(id: "h1", userId: "u1", title: "Alpha Run", category: .fitness, frequency: .daily, startDate: today)
        let h2 = HabitModel(id: "h2", userId: "u1", title: "Beta Read", category: .reading, frequency: .custom, selectedWeekdays: [otherWeekday], startDate: today)
        let h3 = HabitModel(id: "h3", userId: "u1", title: "Archived Sleep", category: .sleep, frequency: .daily, startDate: today, isArchived: true)
        appState.allHabits = [h1, h2, h3]

        let key = DateHelper.dateKey(for: today)
        appState.logsByHabitId["h1"] = [key: HabitLogModel(habitId: "h1", dateKey: key, status: .completed, scheduledDate: today)]

        let vm = HabitListViewModel(
            appState: appState,
            authService: MockAuthService(),
            habitRepository: MockHabitRepository(),
            habitLogRepository: MockHabitLogRepository(),
            notificationService: MockNotificationService()
        )

        // Archived habit h3 excluded
        #expect(vm.items.count == 2)

        // Pending Today should NOT include unscheduled h2
        vm.filter.statusFilter = .pendingToday
        vm.applyFilters()
        #expect(vm.items.isEmpty)

        // Completed Today includes h1
        vm.filter.statusFilter = .completedToday
        vm.applyFilters()
        #expect(vm.items.map(\.habit.id) == ["h1"])

        // Search + category combined
        vm.filter.statusFilter = .all
        vm.filter.selectedCategory = .reading
        vm.filter.searchText = "beta"
        vm.applyFilters()
        #expect(vm.items.map(\.habit.id) == ["h2"])
    }
}
