import Foundation
import Testing
@testable import HabitFlow

struct HabitScheduleTests {
    private let service = HabitScheduleService()
    private let utc = TimeZone(secondsFromGMT: 0) ?? .current

    @Test func weekdaysAndWeekendsScheduling() {
        // 2026-11-30 is Monday (weekday 2), 2026-12-05 is Saturday (weekday 7)
        let start = DateHelper.date(fromDateKey: "2026-11-30", timeZone: utc)!
        let saturday = DateHelper.date(fromDateKey: "2026-12-05", timeZone: utc)!
        let friday = DateHelper.date(fromDateKey: "2026-12-04", timeZone: utc)!

        let weekdayHabit = HabitModel(
            userId: "u1",
            title: "Deep Work",
            category: .productivity,
            frequency: .weekdays,
            startDate: start
        )

        #expect(service.isHabitScheduled(habit: weekdayHabit, on: friday, timeZone: utc))
        #expect(!service.isHabitScheduled(habit: weekdayHabit, on: saturday, timeZone: utc))

        let weekendHabit = HabitModel(
            userId: "u1",
            title: "Long Hike",
            category: .fitness,
            frequency: .weekends,
            startDate: start
        )
        #expect(!service.isHabitScheduled(habit: weekendHabit, on: friday, timeZone: utc))
        #expect(service.isHabitScheduled(habit: weekendHabit, on: saturday, timeZone: utc))
    }

    @Test func customScheduleHistoryPreservesEarlierDays() {
        let dec1 = DateHelper.date(fromDateKey: "2026-12-01", timeZone: utc)! // Tuesday (3)
        let dec2 = DateHelper.date(fromDateKey: "2026-12-02", timeZone: utc)! // Wednesday (4)
        let dec3 = DateHelper.date(fromDateKey: "2026-12-03", timeZone: utc)! // Thursday (5)

        let habit = HabitModel(
            userId: "u1",
            title: "Study",
            category: .study,
            frequency: .custom,
            selectedWeekdays: [5], // Currently Thursdays only
            startDate: dec1
        )

        let history = [
            HabitScheduleModel(frequency: .daily, selectedWeekdays: [1,2,3,4,5,6,7], effectiveDate: dec1),
            HabitScheduleModel(frequency: .custom, selectedWeekdays: [5], effectiveDate: dec3)
        ]

        #expect(service.isHabitScheduled(habit: habit, on: dec1, scheduleHistory: history, timeZone: utc))
        #expect(service.isHabitScheduled(habit: habit, on: dec2, scheduleHistory: history, timeZone: utc))
        #expect(service.isHabitScheduled(habit: habit, on: dec3, scheduleHistory: history, timeZone: utc))
    }

    @Test func archivedAndRestoredLifecycleIntervals() {
        let dec1 = DateHelper.date(fromDateKey: "2026-12-01", timeZone: utc)!
        let dec2 = DateHelper.date(fromDateKey: "2026-12-02", timeZone: utc)!
        let dec3 = DateHelper.date(fromDateKey: "2026-12-03", timeZone: utc)!
        let dec4 = DateHelper.date(fromDateKey: "2026-12-04", timeZone: utc)!
        let dec5 = DateHelper.date(fromDateKey: "2026-12-05", timeZone: utc)!

        let habit = HabitModel(
            userId: "u1",
            title: "Hydration",
            category: .hydration,
            frequency: .daily,
            startDate: dec1
        )

        let lifecycles = [
            HabitLifecycleEvent(eventType: .created, effectiveDate: dec1),
            HabitLifecycleEvent(eventType: .archived, effectiveDate: dec3),
            HabitLifecycleEvent(eventType: .restored, effectiveDate: dec5)
        ]

        #expect(service.isHabitScheduled(habit: habit, on: dec2, lifecycleHistory: lifecycles, timeZone: utc))
        #expect(!service.isHabitScheduled(habit: habit, on: dec3, lifecycleHistory: lifecycles, timeZone: utc))
        #expect(!service.isHabitScheduled(habit: habit, on: dec4, lifecycleHistory: lifecycles, timeZone: utc))
        #expect(service.isHabitScheduled(habit: habit, on: dec5, lifecycleHistory: lifecycles, timeZone: utc))
    }

    @Test func timeZoneBoundaryScheduling() {
        let ny = TimeZone(identifier: "America/New_York")!
        let tokyo = TimeZone(identifier: "Asia/Tokyo")!

        // 2026-12-05T03:00:00Z is Dec 4 22:00 in NY, Dec 5 12:00 in Tokyo
        let instant = Date(timeIntervalSince1970: 1796439600) // 2026-12-05T03:00:00Z
        let nyKey = DateHelper.dateKey(for: instant, timeZone: ny)
        let tokyoKey = DateHelper.dateKey(for: instant, timeZone: tokyo)

        #expect(nyKey == "2026-12-04")
        #expect(tokyoKey == "2026-12-05")
    }
}
