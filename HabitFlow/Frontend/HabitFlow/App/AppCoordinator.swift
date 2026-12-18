import Foundation
import SwiftUI

enum RootFlow: Equatable {
    case splash
    case firebaseConfigMissing(FirebaseConfigurationState)
    case auth
    case biometricSetup(userId: String)
    case biometricLock(userId: String)
    case main
}

@MainActor
final class AppCoordinator: ObservableObject {
    @Published private(set) var flow: RootFlow = .splash

    let dependencies: AppDependencies

    private nonisolated(unsafe) var authObserverToken: AnyObject?
    private var userListenerToken: AnyObject?
    private var habitsListenerToken: AnyObject?
    private var logListenerTokens: [String: AnyObject] = [:]

    private var activeSessionUID: String?
    private var loadedMetaVersions: [String: Date] = [:]
    private var activeTasks: [Task<Void, Never>] = []
    private var isInitialAuthCheck = true
    private var didEnterBackground = false
    private var pendingRegistrationUID: String?

    init(dependencies: AppDependencies) {
        self.dependencies = dependencies
    }

    deinit {
        if let authObserverToken {
            dependencies.authService.removeAuthStateObserver(authObserverToken)
        }
    }

    func start() {
        let configState = FirebaseConfig.shared.configureIfPossible()
        guard configState.isReady else {
            flow = .firebaseConfigMissing(configState)
            return
        }

        if authObserverToken == nil {
            authObserverToken = dependencies.authService.observeAuthState { [weak self] authUser in
                Task { @MainActor [weak self] in
                    self?.handleAuthChange(authUser)
                }
            }
        }
    }

    func retryFirebaseConfiguration() {
        flow = .splash
        start()
    }

    func markRegistrationStarted(forUID uid: String) {
        pendingRegistrationUID = uid
    }

    func completeBiometricSetup(enabled: Bool, forUID uid: String) {
        markBiometricSetupPrompted(forUID: uid)
        if enabled {
            try? dependencies.keychainService.saveBiometricBoundUID(uid)
        }
        pendingRegistrationUID = nil
        if activeSessionUID == uid {
            flow = .main
        }
    }

    func unlockBiometricSession(forUID uid: String) {
        guard activeSessionUID == uid else {
            flow = .auth
            return
        }
        flow = .main
    }

    func fallbackToPasswordSignIn() async {
        await signOut()
    }

    func handleScenePhase(_ phase: ScenePhase) {
        switch phase {
        case .background:
            didEnterBackground = true
        case .active:
            dependencies.appState.refreshReferenceDateIfNeeded()
            if didEnterBackground {
                didEnterBackground = false
                if let uid = activeSessionUID,
                   dependencies.appState.lockOnBackground,
                   dependencies.keychainService.getBiometricBoundUID() == uid,
                   flow == .main {
                    flow = .biometricLock(userId: uid)
                }
            }
        default:
            break
        }
    }

    func signOut() async {
        let previousUID = activeSessionUID
        flow = .auth
        activeSessionUID = nil
        pendingRegistrationUID = nil
        teardownSessionListeners()
        cancelActiveTasks()
        dependencies.appState.resetSessionState()
        dependencies.keychainService.clearBiometricBinding()
        try? dependencies.authService.signOut()
        if let previousUID {
            await dependencies.notificationService.cancelAllReminders(forUserId: previousUID)
        }
    }

    private func handleAuthChange(_ authUser: AuthSessionUser?) {
        guard let authUser else {
            isInitialAuthCheck = false
            activeSessionUID = nil
            pendingRegistrationUID = nil
            teardownSessionListeners()
            cancelActiveTasks()
            dependencies.appState.resetSessionState()
            flow = .auth
            return
        }

        if activeSessionUID == authUser.uid {
            return
        }

        teardownSessionListeners()
        cancelActiveTasks()
        dependencies.appState.resetSessionState()

        activeSessionUID = authUser.uid
        let generation = dependencies.appState.startNewSessionGeneration()
        dependencies.appState.syncStatus = .syncing

        let boundUID = dependencies.keychainService.getBiometricBoundUID()
        let capability = dependencies.biometricService.checkCapability()

        if isInitialAuthCheck && boundUID == authUser.uid {
            flow = .biometricLock(userId: authUser.uid)
        } else if pendingRegistrationUID == authUser.uid ||
                    (!hasPromptedBiometricSetup(forUID: authUser.uid) &&
                     capability.isAvailable &&
                     boundUID != authUser.uid) {
            flow = .biometricSetup(userId: authUser.uid)
        } else {
            flow = .main
        }
        isInitialAuthCheck = false

        attachSessionListeners(uid: authUser.uid, generation: generation)
    }

    private func attachSessionListeners(uid: String, generation: UUID) {
        userListenerToken = dependencies.userRepository.observeUserProfile(uid: uid) { [weak self] result in
            Task { @MainActor [weak self] in
                guard let self,
                      self.activeSessionUID == uid,
                      self.dependencies.appState.sessionGeneration == generation else { return }

                switch result {
                case .success(let (user, metadata)):
                    if let user {
                        self.dependencies.appState.currentUser = user
                    }
                    self.updateSyncStatus(metadata: metadata)
                case .failure(let error):
                    self.dependencies.appState.syncStatus = .error(error)
                }
            }
        }

        habitsListenerToken = dependencies.habitRepository.observeHabits(userId: uid) { [weak self] result in
            Task { @MainActor [weak self] in
                guard let self,
                      self.activeSessionUID == uid,
                      self.dependencies.appState.sessionGeneration == generation else { return }

                switch result {
                case .success(let (habits, metadata)):
                    self.dependencies.appState.allHabits = habits
                    self.updateSyncStatus(metadata: metadata)
                    self.syncLogListeners(for: habits, userId: uid, generation: generation)
                    self.loadHabitHistoriesIfNeeded(for: habits, userId: uid, generation: generation)
                    let task = Task { @MainActor [weak self] in
                        guard let self, self.activeSessionUID == uid else { return }
                        await self.dependencies.notificationService.reconcileReminders(
                            for: habits,
                            userId: uid,
                            privacyMode: self.dependencies.appState.privacyNotificationContent
                        )
                    }
                    self.activeTasks.append(task)
                case .failure(let error):
                    self.dependencies.appState.syncStatus = .error(error)
                }
            }
        }
    }

    private func syncLogListeners(for habits: [HabitModel], userId: String, generation: UUID) {
        let validIds = Set(habits.filter { !$0.deletionPending }.map(\.id))

        for (habitId, token) in logListenerTokens where !validIds.contains(habitId) {
            dependencies.habitLogRepository.removeListener(token)
            logListenerTokens.removeValue(forKey: habitId)
            dependencies.appState.logsByHabitId.removeValue(forKey: habitId)
        }

        let lookbackStart = DateHelper.addDays(
            -AppConfig.defaultHistoryLookbackDays,
            to: dependencies.appState.todayReferenceDate,
            timeZone: dependencies.appState.activeUserTimeZone
        )
        let fromDateKey = DateHelper.dateKey(for: lookbackStart, timeZone: dependencies.appState.activeUserTimeZone)

        for habit in habits where !habit.deletionPending {
            if logListenerTokens[habit.id] != nil { continue }

            let token = dependencies.habitLogRepository.observeLogs(
                userId: userId,
                habitId: habit.id,
                fromDateKey: fromDateKey
            ) { [weak self] result in
                Task { @MainActor [weak self] in
                    guard let self,
                          self.activeSessionUID == userId,
                          self.dependencies.appState.sessionGeneration == generation else { return }

                    switch result {
                    case .success(let (logs, metadata)):
                        var existing = self.dependencies.appState.logsByHabitId[habit.id] ?? [:]
                        for log in logs {
                            existing[log.dateKey] = log
                        }
                        self.dependencies.appState.logsByHabitId[habit.id] = existing
                        self.updateSyncStatus(metadata: metadata)
                    case .failure(let error):
                        self.dependencies.appState.syncStatus = .error(error)
                    }
                }
            }
            logListenerTokens[habit.id] = token
        }
    }

    private func loadHabitHistoriesIfNeeded(for habits: [HabitModel], userId: String, generation: UUID) {
        for habit in habits where !habit.deletionPending {
            if loadedMetaVersions[habit.id] == habit.updatedAt,
               dependencies.appState.scheduleHistoriesByHabitId[habit.id] != nil {
                continue
            }
            loadedMetaVersions[habit.id] = habit.updatedAt

            let task = Task { @MainActor [weak self] in
                guard let self else { return }
                do {
                    async let schedules = self.dependencies.habitRepository.fetchScheduleHistory(
                        userId: userId,
                        habitId: habit.id
                    )
                    async let lifecycles = self.dependencies.habitRepository.fetchLifecycleHistory(
                        userId: userId,
                        habitId: habit.id
                    )
                    let (loadedSchedules, loadedLifecycles) = try await (schedules, lifecycles)
                    guard self.activeSessionUID == userId,
                          self.dependencies.appState.sessionGeneration == generation else { return }
                    self.dependencies.appState.scheduleHistoriesByHabitId[habit.id] = loadedSchedules
                    self.dependencies.appState.lifecycleHistoriesByHabitId[habit.id] = loadedLifecycles
                } catch {
                    // Non-fatal fallback: habit's current schedule remains active.
                }
            }
            activeTasks.append(task)
        }
    }

    private func updateSyncStatus(metadata: SnapshotMetadataInfo) {
        dependencies.appState.syncStatus = .synced(
            isFromCache: metadata.isFromCache,
            hasPendingWrites: metadata.hasPendingWrites,
            Date()
        )
    }

    private func teardownSessionListeners() {
        if let userListenerToken {
            dependencies.userRepository.removeListener(userListenerToken)
            self.userListenerToken = nil
        }
        if let habitsListenerToken {
            dependencies.habitRepository.removeListener(habitsListenerToken)
            self.habitsListenerToken = nil
        }
        for token in logListenerTokens.values {
            dependencies.habitLogRepository.removeListener(token)
        }
        logListenerTokens.removeAll()
        loadedMetaVersions.removeAll()
    }

    private func cancelActiveTasks() {
        for task in activeTasks {
            task.cancel()
        }
        activeTasks.removeAll()
    }

    private func biometricPromptKey(forUID uid: String) -> String {
        "habitflow_biometric_prompted_\(uid)"
    }

    private func hasPromptedBiometricSetup(forUID uid: String) -> Bool {
        UserDefaults.standard.bool(forKey: biometricPromptKey(forUID: uid))
    }

    private func markBiometricSetupPrompted(forUID uid: String) {
        UserDefaults.standard.set(true, forKey: biometricPromptKey(forUID: uid))
    }
}
