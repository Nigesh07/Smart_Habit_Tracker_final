import Foundation

@MainActor
final class StatisticsViewModel: ObservableObject {
    @Published var selectedPeriod: StatisticsPeriod = .weekly {
        didSet { refresh() }
    }
    @Published private(set) var model: StatisticsModel

    private let appState: AppState
    private let statisticsService: StatisticsService

    init(
        appState: AppState,
        statisticsService: StatisticsService
    ) {
        self.appState = appState
        self.statisticsService = statisticsService
        self.model = Self.buildModel(from: appState, period: .weekly, statisticsService: statisticsService)
    }

    func refresh() {
        appState.refreshReferenceDateIfNeeded()
        model = Self.buildModel(
            from: appState,
            period: selectedPeriod,
            statisticsService: statisticsService
        )
    }

    private static func buildModel(
        from appState: AppState,
        period: StatisticsPeriod,
        statisticsService: StatisticsService
    ) -> StatisticsModel {
        let visibleHabits = appState.allHabits.filter {
            !$0.deletionPending && !appState.pendingDeletionHabitIds.contains($0.id)
        }
        let stats = statisticsService.computeStatistics(
            habits: visibleHabits,
            logsByHabitId: appState.logsByHabitId,
            scheduleHistoriesByHabitId: appState.scheduleHistoriesByHabitId,
            lifecycleHistoriesByHabitId: appState.lifecycleHistoriesByHabitId,
            referenceDate: appState.todayReferenceDate,
            timeZone: appState.activeUserTimeZone
        )
        return StatisticsModel(
            selectedPeriod: period,
            stats: stats,
            hasHabits: !visibleHabits.isEmpty
        )
    }
}
