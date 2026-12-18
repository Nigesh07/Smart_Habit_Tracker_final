import Foundation
import Testing
@testable import HabitFlow

struct StatisticsServiceTests {
    private let service = StatisticsService()
    private let utc = TimeZone(secondsFromGMT: 0) ?? .current

    @Test func emptyDatasetHandlesDivisionSafely() {
        let stats = service.computeStatistics(habits: [], logsByHabitId: [:], timeZone: utc)
        #expect(stats.overallCompletionPercentage == 0.0)
        #expect(stats.totalCompletedOccurrences == 0)
        #expect(stats.longestStreak == 0)
        #expect(stats.mostConsistentHabit == nil)
        #expect(stats.weeklyChartPoints.count == 7)
        #expect(stats.monthlyChartPoints.count == 30)
    }

    @Test func computesMostConsistentAndCategoryDistribution() {
        let dec1 = DateHelper.date(fromDateKey: "2026-12-01", timeZone: utc)!
        let dec3 = DateHelper.date(fromDateKey: "2026-12-03", timeZone: utc)!

        let h1 = HabitModel(id: "h1", userId: "u1", title: "Run", category: .fitness, frequency: .daily, startDate: dec1)
        let h2 = HabitModel(id: "h2", userId: "u1", title: "Read", category: .reading, frequency: .daily, startDate: dec1)

        let logs: [String: [String: HabitLogModel]] = [
            "h1": [
                "2026-12-01": HabitLogModel(habitId: "h1", dateKey: "2026-12-01", status: .completed, scheduledDate: dec1),
                "2026-12-02": HabitLogModel(habitId: "h1", dateKey: "2026-12-02", status: .completed, scheduledDate: dec1),
                "2026-12-03": HabitLogModel(habitId: "h1", dateKey: "2026-12-03", status: .completed, scheduledDate: dec3)
            ],
            "h2": [
                "2026-12-01": HabitLogModel(habitId: "h2", dateKey: "2026-12-01", status: .completed, scheduledDate: dec1)
            ]
        ]

        let stats = service.computeStatistics(habits: [h1, h2], logsByHabitId: logs, referenceDate: dec3, timeZone: utc)
        #expect(stats.totalCompletedOccurrences == 4)
        #expect(stats.longestStreak == 3)
        #expect(stats.mostConsistentHabit?.habit.id == "h1")
        #expect(stats.categoryDistribution.count == 2)
    }
}
