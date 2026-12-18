import Foundation

enum StatisticsPeriod: String, CaseIterable, Identifiable {
    case weekly
    case monthly

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .weekly: return "Weekly"
        case .monthly: return "Monthly"
        }
    }
}

struct StatisticsModel: Equatable {
    let selectedPeriod: StatisticsPeriod
    let stats: AggregatedStatistics
    let hasHabits: Bool
}
