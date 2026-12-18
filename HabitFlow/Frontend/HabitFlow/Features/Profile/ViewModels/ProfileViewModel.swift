import Foundation

struct ProfileSummary: Equatable {
    let initials: String
    let fullName: String
    let email: String
    let memberSinceText: String
    let totalActiveHabits: Int
    let totalCompletedOccurrences: Int
    let longestStreak: Int
}

@MainActor
final class ProfileViewModel: ObservableObject {
    @Published private(set) var summary: ProfileSummary

    private let appState: AppState
    private let statisticsService: StatisticsService

    init(appState: AppState, statisticsService: StatisticsService) {
        self.appState = appState
        self.statisticsService = statisticsService
        self.summary = Self.buildSummary(from: appState, statisticsService: statisticsService)
    }

    func refresh() {
        summary = Self.buildSummary(from: appState, statisticsService: statisticsService)
    }

    private static func buildSummary(
        from appState: AppState,
        statisticsService: StatisticsService
    ) -> ProfileSummary {
        let user = appState.currentUser
        let name = user?.name.trimmed.isEmpty == false ? (user?.name ?? "HabitFlow User") : "HabitFlow User"
        let email = user?.email ?? ""
        let createdDate = user?.createdAt ?? Date()

        let stats = statisticsService.computeStatistics(
            habits: appState.allHabits.filter { !$0.deletionPending },
            logsByHabitId: appState.logsByHabitId,
            scheduleHistoriesByHabitId: appState.scheduleHistoriesByHabitId,
            lifecycleHistoriesByHabitId: appState.lifecycleHistoriesByHabitId,
            referenceDate: appState.todayReferenceDate,
            timeZone: appState.activeUserTimeZone
        )

        return ProfileSummary(
            initials: name.initials,
            fullName: name,
            email: email,
            memberSinceText: DateHelper.displayDate(createdDate, timeZone: appState.activeUserTimeZone),
            totalActiveHabits: appState.activeHabits.count,
            totalCompletedOccurrences: stats.totalCompletedOccurrences,
            longestStreak: stats.longestStreak
        )
    }
}
