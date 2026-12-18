import Foundation
import UserNotifications

enum NotificationPermissionStatus: Equatable {
    case notDetermined
    case authorized
    case denied
    case provisional

    var displayName: String {
        switch self {
        case .notDetermined: return "Not Requested"
        case .authorized: return "Allowed"
        case .denied: return "Denied in Settings"
        case .provisional: return "Provisional"
        }
    }
}

protocol NotificationServiceProtocol: AnyObject {
    func getPermissionStatus() async -> NotificationPermissionStatus
    @discardableResult
    func requestPermission() async -> Bool
    func scheduleReminders(for habit: HabitModel, userId: String, privacyMode: Bool) async
    func cancelReminders(forHabitId habitId: String, userId: String) async
    func cancelAllReminders(forUserId userId: String) async
    func cancelAllPendingNotifications() async
    func reconcileReminders(for habits: [HabitModel], userId: String, privacyMode: Bool) async
}

final class NotificationService: NotificationServiceProtocol {
    private let center: UNUserNotificationCenter

    init(center: UNUserNotificationCenter = .current()) {
        self.center = center
    }

    func getPermissionStatus() async -> NotificationPermissionStatus {
        let settings = await center.notificationSettings()
        switch settings.authorizationStatus {
        case .notDetermined: return .notDetermined
        case .authorized, .ephemeral: return .authorized
        case .denied: return .denied
        case .provisional: return .provisional
        @unknown default: return .denied
        }
    }

    @discardableResult
    func requestPermission() async -> Bool {
        do {
            return try await center.requestAuthorization(options: [.alert, .sound, .badge])
        } catch {
            return false
        }
    }

    func scheduleReminders(for habit: HabitModel, userId: String, privacyMode: Bool) async {
        await cancelReminders(forHabitId: habit.id, userId: userId)

        guard habit.reminderEnabled,
              !habit.isArchived,
              !habit.deletionPending,
              habit.userId == userId else {
            return
        }

        let status = await getPermissionStatus()
        guard status == .authorized || status == .provisional else {
            return
        }

        let existingRequests = await center.pendingNotificationRequests()
        var remainingBudget = max(0, Constants.Notifications.maxPendingNotifications - existingRequests.count)
        guard remainingBudget > 0 else { return }

        let requests = buildNotificationRequests(for: habit, userId: userId, privacyMode: privacyMode)
        for request in requests {
            guard remainingBudget > 0 else { break }
            try? await center.add(request)
            remainingBudget -= 1
        }
    }

    func cancelReminders(forHabitId habitId: String, userId: String) async {
        let pending = await center.pendingNotificationRequests()
        let prefix = "\(Constants.Notifications.identifierPrefix).\(userId).\(habitId)."
        let matchingIds = pending.map(\.identifier).filter { $0.hasPrefix(prefix) }
        if !matchingIds.isEmpty {
            center.removePendingNotificationRequests(withIdentifiers: matchingIds)
        }
    }

    func cancelAllReminders(forUserId userId: String) async {
        let pending = await center.pendingNotificationRequests()
        let prefix = "\(Constants.Notifications.identifierPrefix).\(userId)."
        let matchingIds = pending.map(\.identifier).filter { $0.hasPrefix(prefix) }
        if !matchingIds.isEmpty {
            center.removePendingNotificationRequests(withIdentifiers: matchingIds)
        }
    }

    func cancelAllPendingNotifications() async {
        center.removeAllPendingNotificationRequests()
    }

    func reconcileReminders(for habits: [HabitModel], userId: String, privacyMode: Bool) async {
        let status = await getPermissionStatus()
        await cancelAllReminders(forUserId: userId)

        guard status == .authorized || status == .provisional else {
            return
        }

        let activeReminderHabits = habits.filter {
            !$0.isArchived && !$0.deletionPending && $0.reminderEnabled && $0.userId == userId
        }

        var remainingBudget = Constants.Notifications.maxPendingNotifications
        for habit in activeReminderHabits {
            guard remainingBudget > 0 else { break }
            let requests = buildNotificationRequests(for: habit, userId: userId, privacyMode: privacyMode)
            for request in requests {
                guard remainingBudget > 0 else { break }
                try? await center.add(request)
                remainingBudget -= 1
            }
        }
    }

    private func buildNotificationRequests(
        for habit: HabitModel,
        userId: String,
        privacyMode: Bool
    ) -> [UNNotificationRequest] {
        let content = UNMutableNotificationContent()
        content.title = "HabitFlow Reminder"
        if privacyMode {
            content.body = "You have a scheduled routine waiting. Keep your streak alive!"
        } else {
            content.body = "It's time to complete your \(habit.title) habit. Keep your streak alive!"
        }
        content.sound = .default

        if habit.frequency == .daily {
            var components = DateComponents()
            components.hour = habit.reminderHour
            components.minute = habit.reminderMinute
            let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: true)
            let identifier = "\(Constants.Notifications.identifierPrefix).\(userId).\(habit.id).daily"
            return [UNNotificationRequest(identifier: identifier, content: content, trigger: trigger)]
        }

        return habit.effectiveWeekdays.map { weekday in
            var components = DateComponents()
            components.weekday = weekday
            components.hour = habit.reminderHour
            components.minute = habit.reminderMinute
            let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: true)
            let identifier = "\(Constants.Notifications.identifierPrefix).\(userId).\(habit.id).weekday.\(weekday)"
            return UNNotificationRequest(identifier: identifier, content: content, trigger: trigger)
        }
    }
}
