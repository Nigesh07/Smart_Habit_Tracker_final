import Foundation

enum AppConfig {
    static let appName = "HabitFlow"
    static let appTagline = "Small steps. Lasting change."
    static let bundleIdentifier = Bundle.main.bundleIdentifier ?? "com.habitflow.app"
    static let minimumPasswordLength = 8
    static let maxHabitTitleLength = 80
    static let maxHabitNotesLength = 300
    static let defaultHistoryLookbackDays = 120
    static let historyPageSize = 30

    static var isUITesting: Bool {
        #if DEBUG
        return ProcessInfo.processInfo.arguments.contains("--uitesting")
        #else
        return false
        #endif
    }
}
