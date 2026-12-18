import Foundation

final class HabitScheduleService {
    func isHabitScheduled(
        habit: HabitModel,
        on date: Date,
        scheduleHistory: [HabitScheduleModel] = [],
        lifecycleHistory: [HabitLifecycleEvent] = [],
        timeZone: TimeZone = .current
    ) -> Bool {
        if habit.deletionPending {
            return false
        }

        let targetDay = DateHelper.startOfDay(for: date, timeZone: timeZone)
        let startDay = DateHelper.startOfDay(for: habit.startDate, timeZone: timeZone)

        guard targetDay >= startDay else {
            return false
        }

        if isArchived(on: targetDay, habit: habit, lifecycleHistory: lifecycleHistory, timeZone: timeZone) {
            return false
        }

        let effectiveWeekdays = activeWeekdays(
            on: targetDay,
            habit: habit,
            scheduleHistory: scheduleHistory,
            timeZone: timeZone
        )
        let weekday = DateHelper.weekday(for: targetDay, timeZone: timeZone)
        return effectiveWeekdays.contains(weekday)
    }

    func activeWeekdays(
        on targetDay: Date,
        habit: HabitModel,
        scheduleHistory: [HabitScheduleModel],
        timeZone: TimeZone = .current
    ) -> [Int] {
        guard !scheduleHistory.isEmpty else {
            return habit.effectiveWeekdays
        }

        let normalizedTarget = DateHelper.startOfDay(for: targetDay, timeZone: timeZone)
        let sorted = scheduleHistory.sorted { lhs, rhs in
            let lhsDay = DateHelper.startOfDay(for: lhs.effectiveDate, timeZone: timeZone)
            let rhsDay = DateHelper.startOfDay(for: rhs.effectiveDate, timeZone: timeZone)
            if lhsDay != rhsDay {
                return lhsDay < rhsDay
            }
            return lhs.effectiveDate < rhs.effectiveDate
        }

        var matched: HabitScheduleModel?
        for item in sorted {
            let effectiveDay = DateHelper.startOfDay(for: item.effectiveDate, timeZone: timeZone)
            if effectiveDay <= normalizedTarget {
                matched = item
            } else {
                break
            }
        }

        if let matched {
            return matched.effectiveWeekdays
        }

        // If target date is before the first recorded schedule entry (rare), use earliest recorded schedule.
        return sorted.first?.effectiveWeekdays ?? habit.effectiveWeekdays
    }

    func isArchived(
        on targetDay: Date,
        habit: HabitModel,
        lifecycleHistory: [HabitLifecycleEvent],
        timeZone: TimeZone = .current
    ) -> Bool {
        let normalizedTarget = DateHelper.startOfDay(for: targetDay, timeZone: timeZone)

        if lifecycleHistory.isEmpty {
            if habit.isArchived, let archivedAt = habit.archivedAt {
                let archivedDay = DateHelper.startOfDay(for: archivedAt, timeZone: timeZone)
                return normalizedTarget >= archivedDay
            }
            return false
        }

        let sorted = lifecycleHistory.sorted { lhs, rhs in
            let lhsDay = DateHelper.startOfDay(for: lhs.effectiveDate, timeZone: timeZone)
            let rhsDay = DateHelper.startOfDay(for: rhs.effectiveDate, timeZone: timeZone)
            if lhsDay != rhsDay {
                return lhsDay < rhsDay
            }
            return lhs.effectiveDate < rhs.effectiveDate
        }

        var currentlyArchived = false
        for event in sorted {
            let eventDay = DateHelper.startOfDay(for: event.effectiveDate, timeZone: timeZone)
            guard eventDay <= normalizedTarget else { break }
            switch event.eventType {
            case .created, .restored:
                currentlyArchived = false
            case .archived:
                currentlyArchived = true
            }
        }

        return currentlyArchived
    }
}
