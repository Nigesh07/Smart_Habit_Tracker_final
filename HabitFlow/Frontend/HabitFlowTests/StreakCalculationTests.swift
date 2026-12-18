import Foundation
import Testing
@testable import HabitFlow

struct StreakCalculationTests {
    private let service = StreakCalculationService()
    private let utc = TimeZone(secondsFromGMT: 0) ?? .current

    private func makeLog(habitId: String, key: String, status: HabitStatus) -> HabitLogModel {
        let day = DateHelper.date(fromDateKey: key, timeZone: utc)!
        return HabitLogModel(habitId: habitId, dateKey: key, status: status, scheduledDate: day)
    }

    @Test func dailyHabitStreakAndPendingTodayPreservation() {
        let dec1 = DateHelper.date(fromDateKey: "2026-12-01", timeZone: utc)!
        let dec5 = DateHelper.date(fromDateKey: "2026-12-05", timeZone: utc)!
        let habit = HabitModel(id: "h1", userId: "u1", title: "Run", category: .fitness, frequency: .daily, startDate: dec1)

        let logs: [String: HabitLogModel] = [
            "2026-12-01": makeLog(habitId: "h1", key: "2026-12-01", status: .completed),
            "2026-12-02": makeLog(habitId: "h1", key: "2026-12-02", status: .completed),
            "2026-12-03": makeLog(habitId: "h1", key: "2026-12-03", status: .completed),
            "2026-12-04": makeLog(habitId: "h1", key: "2026-12-04", status: .completed)
            // 2026-12-05 is today and pending: must not break current streak!
        ]

        let metrics = service.calculateMetrics(for: habit, logsByDateKey: logs, referenceDate: dec5, timeZone: utc)
        #expect(metrics.currentStreak == 4)
        #expect(metrics.longestStreak == 4)
        #expect(metrics.totalCompleted == 4)
        #expect(metrics.missedScheduled == 0)
    }

    @Test func skippedAndMissedOccurrencesBreakStreak() {
        let dec1 = DateHelper.date(fromDateKey: "2026-12-01", timeZone: utc)!
        let dec5 = DateHelper.date(fromDateKey: "2026-12-05", timeZone: utc)!
        let habit = HabitModel(id: "h1", userId: "u1", title: "Read", category: .reading, frequency: .daily, startDate: dec1)

        let logs: [String: HabitLogModel] = [
            "2026-12-01": makeLog(habitId: "h1", key: "2026-12-01", status: .completed),
            "2026-12-02": makeLog(habitId: "h1", key: "2026-12-02", status: .completed),
            "2026-12-03": makeLog(habitId: "h1", key: "2026-12-03", status: .skipped),
            // 2026-12-04 missed
            "2026-12-05": makeLog(habitId: "h1", key: "2026-12-05", status: .completed)
        ]

        let metrics = service.calculateMetrics(for: habit, logsByDateKey: logs, referenceDate: dec5, timeZone: utc)
        #expect(metrics.currentStreak == 1)
        #expect(metrics.longestStreak == 2)
        #expect(metrics.totalCompleted == 3)
        #expect(metrics.totalSkipped == 1)
        #expect(metrics.missedScheduled == 1)
    }

    @Test func unscheduledDaysAndArchivedPeriodsDoNotBreakStreak() {
        // 2026-11-30 Mon(2), Dec 1 Tue(3), Dec 2 Wed(4), Dec 3 Thu(5), Dec 4 Fri(6), Dec 5 Sat(7)
        let start = DateHelper.date(fromDateKey: "2026-11-30", timeZone: utc)!
        let dec3 = DateHelper.date(fromDateKey: "2026-12-03", timeZone: utc)!
        let dec5 = DateHelper.date(fromDateKey: "2026-12-05", timeZone: utc)!

        // Custom schedule: Mon(2), Wed(4), Sat(7)
        let habit = HabitModel(
            id: "h1",
            userId: "u1",
            title: "Workout",
            category: .fitness,
            frequency: .custom,
            selectedWeekdays: [2, 4, 7],
            startDate: start
        )

        // Archive on Dec 2 (Wed) and restore on Dec 5 (Sat): Dec 2 shouldn't count as missed!
        let lifecycles = [
            HabitLifecycleEvent(eventType: .created, effectiveDate: start),
            HabitLifecycleEvent(eventType: .archived, effectiveDate: DateHelper.date(fromDateKey: "2026-12-02", timeZone: utc)!),
            HabitLifecycleEvent(eventType: .restored, effectiveDate: dec5)
        ]

        let logs: [String: HabitLogModel] = [
            "2026-11-30": makeLog(habitId: "h1", key: "2026-11-30", status: .completed),
            "2026-12-05": makeLog(habitId: "h1", key: "2026-12-05", status: .completed)
        ]

        let metrics = service.calculateMetrics(
            for: habit,
            logsByDateKey: logs,
            lifecycleHistory: lifecycles,
            referenceDate: dec5,
            timeZone: utc
        )
        #expect(metrics.currentStreak == 2)
        #expect(metrics.longestStreak == 2)
        #expect(metrics.missedScheduled == 0)
        _ = dec3
    }
}
