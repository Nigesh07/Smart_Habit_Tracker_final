import Foundation

enum Constants {
    enum FirestoreCollections {
        static let users = "users"
        static let habits = "habits"
        static let logs = "logs"
        static let scheduleHistory = "scheduleHistory"
        static let lifecycleHistory = "lifecycleHistory"
    }

    enum FirestoreFields {
        static let uid = "uid"
        static let name = "name"
        static let email = "email"
        static let timeZoneIdentifier = "timeZoneIdentifier"
        static let createdAt = "createdAt"
        static let updatedAt = "updatedAt"

        static let id = "id"
        static let userId = "userId"
        static let title = "title"
        static let category = "category"
        static let frequency = "frequency"
        static let selectedWeekdays = "selectedWeekdays"
        static let startDate = "startDate"
        static let reminderEnabled = "reminderEnabled"
        static let reminderHour = "reminderHour"
        static let reminderMinute = "reminderMinute"
        static let notes = "notes"
        static let isArchived = "isArchived"
        static let archivedAt = "archivedAt"
        static let deletionPending = "deletionPending"

        static let habitId = "habitId"
        static let dateKey = "dateKey"
        static let status = "status"
        static let scheduledDate = "scheduledDate"
        static let completedAt = "completedAt"
        static let effectiveDate = "effectiveDate"
        static let eventType = "eventType"
    }

    enum Keychain {
        static let service = "com.habitflow.app.keychain"
        static let biometricUIDAccount = "biometric_bound_uid"
    }

    enum UserDefaultsKeys {
        static let appearanceMode = "habitflow_appearance_mode"
        static let lockOnBackground = "habitflow_lock_on_background"
        static let privacyNotificationContent = "habitflow_privacy_notifications"
    }

    enum Notifications {
        static let identifierPrefix = "habitflow"
        static let maxPendingNotifications = 60
    }
}
