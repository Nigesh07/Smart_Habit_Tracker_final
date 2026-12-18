import Foundation

@MainActor
final class SettingsViewModel: ObservableObject {
    @Published var settings = UserSettingsModel()
    @Published var statusMessage: String?
    @Published var errorMessage: String?
    @Published var isSendingReset: Bool = false

    private let appState: AppState
    private let authService: AuthServiceProtocol
    private let biometricService: BiometricServiceProtocol
    private let keychainService: KeychainServiceProtocol
    private let notificationService: NotificationServiceProtocol

    init(
        appState: AppState,
        authService: AuthServiceProtocol,
        biometricService: BiometricServiceProtocol,
        keychainService: KeychainServiceProtocol,
        notificationService: NotificationServiceProtocol
    ) {
        self.appState = appState
        self.authService = authService
        self.biometricService = biometricService
        self.keychainService = keychainService
        self.notificationService = notificationService
    }

    func loadSettings() async {
        let capability = biometricService.checkCapability()
        let currentUID = authService.currentUser?.uid ?? appState.currentUser?.uid
        let boundUID = keychainService.getBiometricBoundUID()
        let notifStatus = await notificationService.getPermissionStatus()

        settings = UserSettingsModel(
            biometricEnabled: currentUID != nil && boundUID == currentUID,
            biometricCapability: capability,
            lockOnBackground: appState.lockOnBackground,
            notificationStatus: notifStatus,
            privacyNotificationContent: appState.privacyNotificationContent,
            appearanceMode: appState.appearanceMode
        )
    }

    func toggleBiometricProtection(_ enable: Bool) async {
        errorMessage = nil
        statusMessage = nil

        guard let uid = authService.currentUser?.uid ?? appState.currentUser?.uid else {
            errorMessage = AppError.sessionExpired.localizedDescription
            return
        }

        if enable {
            do {
                try await biometricService.authenticateWithBiometrics(
                    reason: "Verify your identity to enable biometric lock."
                )
                try keychainService.saveBiometricBoundUID(uid)
                settings.biometricEnabled = true
                statusMessage = "\(settings.biometricCapability.kind.displayName) protection enabled."
            } catch let error as AppError {
                settings.biometricEnabled = false
                errorMessage = error.localizedDescription
            } catch {
                settings.biometricEnabled = false
                errorMessage = AppError.mapLocalAuthError(error).localizedDescription
            }
        } else {
            keychainService.clearBiometricBinding()
            settings.biometricEnabled = false
            statusMessage = "Biometric protection disabled."
        }
    }

    func setLockOnBackground(_ enabled: Bool) {
        appState.lockOnBackground = enabled
        settings.lockOnBackground = enabled
    }

    func setAppearanceMode(_ mode: AppearanceMode) {
        appState.appearanceMode = mode
        settings.appearanceMode = mode
    }

    func setPrivacyNotificationContent(_ enabled: Bool) async {
        appState.privacyNotificationContent = enabled
        settings.privacyNotificationContent = enabled
        if let uid = authService.currentUser?.uid ?? appState.currentUser?.uid {
            await notificationService.reconcileReminders(
                for: appState.allHabits,
                userId: uid,
                privacyMode: enabled
            )
        }
    }

    func requestNotificationPermission() async {
        let granted = await notificationService.requestPermission()
        settings.notificationStatus = await notificationService.getPermissionStatus()
        if granted, let uid = authService.currentUser?.uid ?? appState.currentUser?.uid {
            await notificationService.reconcileReminders(
                for: appState.allHabits,
                userId: uid,
                privacyMode: appState.privacyNotificationContent
            )
            statusMessage = "Habit reminders are active."
        } else if settings.notificationStatus == .denied {
            errorMessage = AppError.notificationPermissionDenied.localizedDescription
        }
    }

    func sendPasswordReset() async {
        guard !isSendingReset,
              let email = appState.currentUser?.email ?? authService.currentUser?.email else {
            return
        }
        isSendingReset = true
        errorMessage = nil
        statusMessage = nil
        defer { isSendingReset = false }

        do {
            try await authService.sendPasswordReset(email: email)
            statusMessage = "Password reset instructions have been sent to \(email)."
        } catch {
            errorMessage = (error as? AppError)?.localizedDescription ?? error.localizedDescription
        }
    }
}
