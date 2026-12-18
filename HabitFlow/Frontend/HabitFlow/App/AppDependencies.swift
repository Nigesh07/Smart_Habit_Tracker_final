import Foundation

final class AppDependencies {
    let authService: AuthServiceProtocol
    let userRepository: UserRepositoryProtocol
    let habitRepository: HabitRepositoryProtocol
    let habitLogRepository: HabitLogRepositoryProtocol
    let biometricService: BiometricServiceProtocol
    let keychainService: KeychainServiceProtocol
    let notificationService: NotificationServiceProtocol
    let scheduleService: HabitScheduleService
    let streakService: StreakCalculationService
    let statisticsService: StatisticsService
    let appState: AppState

    @MainActor
    init(
        authService: AuthServiceProtocol,
        userRepository: UserRepositoryProtocol,
        habitRepository: HabitRepositoryProtocol,
        habitLogRepository: HabitLogRepositoryProtocol,
        biometricService: BiometricServiceProtocol,
        keychainService: KeychainServiceProtocol,
        notificationService: NotificationServiceProtocol,
        scheduleService: HabitScheduleService = HabitScheduleService(),
        streakService: StreakCalculationService? = nil,
        statisticsService: StatisticsService? = nil,
        appState: AppState? = nil
    ) {
        let resolvedStreak = streakService ?? StreakCalculationService(scheduleService: scheduleService)
        let resolvedStats = statisticsService ?? StatisticsService(
            scheduleService: scheduleService,
            streakService: resolvedStreak
        )
        let resolvedState = appState ?? AppState(
            scheduleService: scheduleService,
            streakService: resolvedStreak
        )

        self.authService = authService
        self.userRepository = userRepository
        self.habitRepository = habitRepository
        self.habitLogRepository = habitLogRepository
        self.biometricService = biometricService
        self.keychainService = keychainService
        self.notificationService = notificationService
        self.scheduleService = scheduleService
        self.streakService = resolvedStreak
        self.statisticsService = resolvedStats
        self.appState = resolvedState
    }

    @MainActor
    static func makeProduction() -> AppDependencies {
        #if DEBUG
        if AppConfig.isUITesting {
            return makeUITestingContainer()
        }
        #endif

        let firestoreService = FirestoreService()
        return AppDependencies(
            authService: FirebaseAuthService(),
            userRepository: UserRepository(firestoreService: firestoreService),
            habitRepository: HabitRepository(firestoreService: firestoreService),
            habitLogRepository: HabitLogRepository(firestoreService: firestoreService),
            biometricService: BiometricService(),
            keychainService: KeychainService(),
            notificationService: NotificationService()
        )
    }

    #if DEBUG
    @MainActor
    private static func makeUITestingContainer() -> AppDependencies {
        let store = UITestInMemoryStore()
        return AppDependencies(
            authService: store,
            userRepository: store,
            habitRepository: store,
            habitLogRepository: store,
            biometricService: UITestBiometricService(),
            keychainService: UITestKeychainService(),
            notificationService: NotificationService()
        )
    }
    #endif
}

#if DEBUG
private final class UITestBiometricService: BiometricServiceProtocol {
    func checkCapability() -> BiometricCapability {
        BiometricCapability(isAvailable: false, isPasscodeAvailable: false, kind: .none, unavailableReason: "Simulator UI test mode")
    }
    func authenticateWithBiometrics(reason: String) async throws {}
    func authenticateWithPasscodeFallback(reason: String) async throws {}
}

private final class UITestKeychainService: KeychainServiceProtocol {
    private var uid: String?
    func saveBiometricBoundUID(_ uid: String) throws { self.uid = uid }
    func getBiometricBoundUID() -> String? { uid }
    func clearBiometricBinding() { uid = nil }
}

private final class UITestInMemoryStore:
    AuthServiceProtocol,
    UserRepositoryProtocol,
    HabitRepositoryProtocol,
    HabitLogRepositoryProtocol {

    private var activeUser: AuthSessionUser?
    private var users: [String: UserModel] = [:]
    private var passwords: [String: String] = [:]
    private var habitsByUser: [String: [HabitModel]] = [:]
    private var logsByUser: [String: [String: [HabitLogModel]]] = [:]
    private var schedulesByHabit: [String: [HabitScheduleModel]] = [:]
    private var lifecyclesByHabit: [String: [HabitLifecycleEvent]] = [:]

    private var authObservers: [UUID: (AuthSessionUser?) -> Void] = [:]
    private var userObservers: [UUID: (String, (Result<(UserModel?, SnapshotMetadataInfo), AppError>) -> Void)] = [:]
    private var habitObservers: [UUID: (String, (Result<([HabitModel], SnapshotMetadataInfo), AppError>) -> Void)] = [:]
    private var logObservers: [UUID: (String, String, (Result<([HabitLogModel], SnapshotMetadataInfo), AppError>) -> Void)] = [:]

    private final class Token: NSObject {
        let id: UUID
        init(id: UUID) { self.id = id }
    }

    var currentUser: AuthSessionUser? { activeUser }

    init() {
        let demoUID = "uitest-user-1"
        let demoUser = UserModel(uid: demoUID, name: "Alex Morgan", email: "alex@habitflow.test")
        users[demoUID] = demoUser
        passwords["alex@habitflow.test"] = "Password123"
        let habit = HabitModel(
            id: "uitest-habit-1",
            userId: demoUID,
            title: "Morning Run",
            category: .fitness,
            frequency: .daily,
            startDate: DateHelper.addDays(-3, to: Date())
        )
        habitsByUser[demoUID] = [habit]
        schedulesByHabit[habit.id] = [HabitScheduleModel(frequency: .daily, selectedWeekdays: [1,2,3,4,5,6,7], effectiveDate: habit.startDate)]
        lifecyclesByHabit[habit.id] = [HabitLifecycleEvent(eventType: .created, effectiveDate: habit.startDate)]
    }

    func register(email: String, password: String) async throws -> AuthSessionUser {
        let normalized = email.trimmed.lowercased()
        if passwords[normalized] != nil {
            throw AppError.authentication("An account with this email address already exists.")
        }
        let uid = "uid-\(UUID().uuidString.prefix(8))"
        passwords[normalized] = password
        let session = AuthSessionUser(uid: uid, email: normalized, displayName: nil)
        activeUser = session
        authObservers.values.forEach { $0(session) }
        return session
    }

    func signIn(email: String, password: String) async throws -> AuthSessionUser {
        let normalized = email.trimmed.lowercased()
        guard passwords[normalized] == password,
              let user = users.values.first(where: { $0.email.lowercased() == normalized }) else {
            throw AppError.authentication("Invalid email or password. Please check your credentials and try again.")
        }
        let session = AuthSessionUser(uid: user.uid, email: user.email, displayName: user.name)
        activeUser = session
        authObservers.values.forEach { $0(session) }
        return session
    }

    func sendPasswordReset(email: String) async throws {}

    func signOut() throws {
        activeUser = nil
        authObservers.values.forEach { $0(nil) }
    }

    func observeAuthState(_ onChange: @escaping (AuthSessionUser?) -> Void) -> AnyObject {
        let id = UUID()
        authObservers[id] = onChange
        onChange(activeUser)
        return Token(id: id)
    }

    func removeAuthStateObserver(_ token: AnyObject) {
        if let t = token as? Token { authObservers.removeValue(forKey: t.id) }
    }

    func createUserProfile(_ user: UserModel) async throws {
        users[user.uid] = user
        notifyUser(uid: user.uid)
    }

    func fetchUserProfile(uid: String) async throws -> UserModel? { users[uid] }

    func updateUserName(uid: String, name: String) async throws {
        users[uid]?.name = name
        notifyUser(uid: uid)
    }

    func updateUserTimeZone(uid: String, timeZoneIdentifier: String) async throws {
        users[uid]?.timeZoneIdentifier = timeZoneIdentifier
        notifyUser(uid: uid)
    }

    func observeUserProfile(uid: String, onChange: @escaping (Result<(UserModel?, SnapshotMetadataInfo), AppError>) -> Void) -> AnyObject {
        let id = UUID()
        userObservers[id] = (uid, onChange)
        onChange(.success((users[uid], .serverSynced)))
        return Token(id: id)
    }

    func removeListener(_ token: AnyObject) {
        if let t = token as? Token {
            userObservers.removeValue(forKey: t.id)
            habitObservers.removeValue(forKey: t.id)
            logObservers.removeValue(forKey: t.id)
        }
    }

    func createHabit(_ habit: HabitModel, initialSchedule: HabitScheduleModel, initialLifecycleEvent: HabitLifecycleEvent) async throws {
        var list = habitsByUser[habit.userId] ?? []
        list.append(habit)
        habitsByUser[habit.userId] = list
        schedulesByHabit[habit.id] = [initialSchedule]
        lifecyclesByHabit[habit.id] = [initialLifecycleEvent]
        notifyHabits(userId: habit.userId)
    }

    func updateHabit(_ habit: HabitModel, newScheduleIfChanged: HabitScheduleModel?) async throws {
        var list = habitsByUser[habit.userId] ?? []
        if let idx = list.firstIndex(where: { $0.id == habit.id }) {
            list[idx] = habit
            habitsByUser[habit.userId] = list
        }
        if let s = newScheduleIfChanged {
            schedulesByHabit[habit.id, default: []].append(s)
        }
        notifyHabits(userId: habit.userId)
    }

    func archiveHabit(userId: String, habitId: String, archivedAt: Date) async throws {
        var list = habitsByUser[userId] ?? []
        if let idx = list.firstIndex(where: { $0.id == habitId }) {
            list[idx].isArchived = true
            list[idx].archivedAt = archivedAt
            habitsByUser[userId] = list
        }
        lifecyclesByHabit[habitId, default: []].append(HabitLifecycleEvent(eventType: .archived, effectiveDate: archivedAt))
        notifyHabits(userId: userId)
    }

    func restoreHabit(userId: String, habitId: String, restoredAt: Date) async throws {
        var list = habitsByUser[userId] ?? []
        if let idx = list.firstIndex(where: { $0.id == habitId }) {
            list[idx].isArchived = false
            list[idx].archivedAt = nil
            habitsByUser[userId] = list
        }
        lifecyclesByHabit[habitId, default: []].append(HabitLifecycleEvent(eventType: .restored, effectiveDate: restoredAt))
        notifyHabits(userId: userId)
    }

    func deleteHabitPermanently(userId: String, habitId: String) async throws {
        habitsByUser[userId]?.removeAll { $0.id == habitId }
        logsByUser[userId]?.removeValue(forKey: habitId)
        schedulesByHabit.removeValue(forKey: habitId)
        lifecyclesByHabit.removeValue(forKey: habitId)
        notifyHabits(userId: userId)
    }

    func fetchScheduleHistory(userId: String, habitId: String) async throws -> [HabitScheduleModel] {
        schedulesByHabit[habitId] ?? []
    }

    func fetchLifecycleHistory(userId: String, habitId: String) async throws -> [HabitLifecycleEvent] {
        lifecyclesByHabit[habitId] ?? []
    }

    func observeHabits(userId: String, onChange: @escaping (Result<([HabitModel], SnapshotMetadataInfo), AppError>) -> Void) -> AnyObject {
        let id = UUID()
        habitObservers[id] = (userId, onChange)
        onChange(.success((habitsByUser[userId] ?? [], .serverSynced)))
        return Token(id: id)
    }

    func upsertLog(userId: String, log: HabitLogModel) async throws {
        var userLogs = logsByUser[userId] ?? [:]
        var habitLogs = userLogs[log.habitId] ?? []
        if let idx = habitLogs.firstIndex(where: { $0.dateKey == log.dateKey }) {
            habitLogs[idx] = log
        } else {
            habitLogs.append(log)
        }
        userLogs[log.habitId] = habitLogs
        logsByUser[userId] = userLogs
        notifyLogs(userId: userId, habitId: log.habitId)
    }

    func fetchLogs(userId: String, habitId: String, fromDateKey: String?, toDateKey: String?) async throws -> [HabitLogModel] {
        (logsByUser[userId]?[habitId] ?? []).sorted { $0.dateKey < $1.dateKey }
    }

    func fetchLogsPage(userId: String, habitId: String, pageSize: Int, beforeDateKey: String?) async throws -> HabitLogPage {
        let all = (logsByUser[userId]?[habitId] ?? []).sorted { $0.dateKey > $1.dateKey }
        return HabitLogPage(logs: Array(all.prefix(pageSize)), lastDateKey: all.last?.dateKey, hasMore: false)
    }

    func observeLogs(userId: String, habitId: String, fromDateKey: String, onChange: @escaping (Result<([HabitLogModel], SnapshotMetadataInfo), AppError>) -> Void) -> AnyObject {
        let id = UUID()
        logObservers[id] = (userId, habitId, onChange)
        let list = logsByUser[userId]?[habitId] ?? []
        onChange(.success((list, .serverSynced)))
        return Token(id: id)
    }

    private func notifyUser(uid: String) {
        for (_, entry) in userObservers where entry.0 == uid {
            entry.1(.success((users[uid], .serverSynced)))
        }
    }

    private func notifyHabits(userId: String) {
        for (_, entry) in habitObservers where entry.0 == userId {
            entry.1(.success((habitsByUser[userId] ?? [], .serverSynced)))
        }
    }

    private func notifyLogs(userId: String, habitId: String) {
        let list = logsByUser[userId]?[habitId] ?? []
        for (_, entry) in logObservers where entry.0 == userId && entry.1 == habitId {
            entry.2(.success((list, .serverSynced)))
        }
    }
}
#endif
