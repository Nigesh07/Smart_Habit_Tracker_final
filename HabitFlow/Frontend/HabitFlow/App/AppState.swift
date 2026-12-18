import Foundation
import SwiftUI

enum AppearanceMode: String, CaseIterable, Identifiable {
    case system
    case light
    case dark

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .system: return "System"
        case .light: return "Light"
        case .dark: return "Dark"
        }
    }

    var colorScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }
}

enum SyncStatus: Equatable {
    case idle
    case syncing
    case synced(isFromCache: Bool, hasPendingWrites: Bool, Date)
    case error(AppError)

    var label: String {
        switch self {
        case .idle:
            return "Ready"
        case .syncing:
            return "Syncing..."
        case .synced(let isFromCache, let hasPendingWrites, _):
            if hasPendingWrites {
                return "Pending sync..."
            }
            if isFromCache {
                return "Offline (cached)"
            }
            return "Synced"
        case .error:
            return "Sync issue"
        }
    }

    var isOfflineOrPending: Bool {
        switch self {
        case .synced(let isFromCache, let hasPendingWrites, _):
            return isFromCache || hasPendingWrites
        case .error:
            return true
        default:
            return false
        }
    }
}

@MainActor
final class AppState: ObservableObject {
    @Published var currentUser: UserModel?
    @Published var allHabits: [HabitModel] = []
    @Published var logsByHabitId: [String: [String: HabitLogModel]] = [:]
    @Published var scheduleHistoriesByHabitId: [String: [HabitScheduleModel]] = [:]
    @Published var lifecycleHistoriesByHabitId: [String: [HabitLifecycleEvent]] = [:]
    @Published var pendingDeletionHabitIds: Set<String> = []
    @Published var syncStatus: SyncStatus = .idle
    @Published var todayReferenceDate: Date = Date()
    @Published private(set) var sessionGeneration: UUID = UUID()

    @Published var appearanceMode: AppearanceMode {
        didSet {
            UserDefaults.standard.set(appearanceMode.rawValue, forKey: Constants.UserDefaultsKeys.appearanceMode)
        }
    }

    @Published var lockOnBackground: Bool {
        didSet {
            UserDefaults.standard.set(lockOnBackground, forKey: Constants.UserDefaultsKeys.lockOnBackground)
        }
    }

    @Published var privacyNotificationContent: Bool {
        didSet {
            UserDefaults.standard.set(privacyNotificationContent, forKey: Constants.UserDefaultsKeys.privacyNotificationContent)
        }
    }

    private let scheduleService: HabitScheduleService
    private let streakService: StreakCalculationService

    init(
        scheduleService: HabitScheduleService = HabitScheduleService(),
        streakService: StreakCalculationService = StreakCalculationService()
    ) {
        self.scheduleService = scheduleService
        self.streakService = streakService

        let savedAppearance = UserDefaults.standard.string(forKey: Constants.UserDefaultsKeys.appearanceMode) ?? ""
        self.appearanceMode = AppearanceMode(rawValue: savedAppearance) ?? .system

        if UserDefaults.standard.object(forKey: Constants.UserDefaultsKeys.lockOnBackground) != nil {
            self.lockOnBackground = UserDefaults.standard.bool(forKey: Constants.UserDefaultsKeys.lockOnBackground)
        } else {
            self.lockOnBackground = true
        }

        self.privacyNotificationContent = UserDefaults.standard.bool(
            forKey: Constants.UserDefaultsKeys.privacyNotificationContent
        )
    }

    var activeUserTimeZone: TimeZone {
        currentUser?.timeZone ?? .current
    }

    var activeHabits: [HabitModel] {
        allHabits.filter {
            !$0.isArchived && !$0.deletionPending && !pendingDeletionHabitIds.contains($0.id)
        }
    }

    var archivedHabits: [HabitModel] {
        allHabits.filter {
            $0.isArchived && !$0.deletionPending && !pendingDeletionHabitIds.contains($0.id)
        }
    }

    func habit(withId id: String) -> HabitModel? {
        allHabits.first { $0.id == id && !$0.deletionPending && !pendingDeletionHabitIds.contains($0.id) }
    }

    func isScheduledToday(_ habit: HabitModel) -> Bool {
        isScheduled(habit, on: todayReferenceDate)
    }

    func isScheduled(_ habit: HabitModel, on date: Date) -> Bool {
        scheduleService.isHabitScheduled(
            habit: habit,
            on: date,
            scheduleHistory: scheduleHistoriesByHabitId[habit.id] ?? [],
            lifecycleHistory: lifecycleHistoriesByHabitId[habit.id] ?? [],
            timeZone: activeUserTimeZone
        )
    }

    func status(for habit: HabitModel, on date: Date) -> HabitStatus {
        let key = DateHelper.dateKey(for: date, timeZone: activeUserTimeZone)
        return logsByHabitId[habit.id]?[key]?.status ?? .pending
    }

    func todayStatus(for habit: HabitModel) -> HabitStatus {
        status(for: habit, on: todayReferenceDate)
    }

    func streakMetrics(for habit: HabitModel) -> HabitStreakMetrics {
        streakService.calculateMetrics(
            for: habit,
            logsByDateKey: logsByHabitId[habit.id] ?? [:],
            scheduleHistory: scheduleHistoriesByHabitId[habit.id] ?? [],
            lifecycleHistory: lifecycleHistoriesByHabitId[habit.id] ?? [],
            referenceDate: todayReferenceDate,
            timeZone: activeUserTimeZone
        )
    }

    func refreshReferenceDateIfNeeded() {
        let now = Date()
        let currentKey = DateHelper.dateKey(for: todayReferenceDate, timeZone: activeUserTimeZone)
        let newKey = DateHelper.dateKey(for: now, timeZone: activeUserTimeZone)
        if currentKey != newKey {
            todayReferenceDate = now
        }
    }

    func startNewSessionGeneration() -> UUID {
        let newGen = UUID()
        sessionGeneration = newGen
        return newGen
    }

    func resetSessionState() {
        sessionGeneration = UUID()
        currentUser = nil
        allHabits = []
        logsByHabitId = [:]
        scheduleHistoriesByHabitId = [:]
        lifecycleHistoriesByHabitId = [:]
        pendingDeletionHabitIds = []
        syncStatus = .idle
        todayReferenceDate = Date()
    }
}
