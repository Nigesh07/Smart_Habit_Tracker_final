import Foundation

struct UserSettingsModel: Equatable {
    var biometricEnabled: Bool = false
    var biometricCapability: BiometricCapability = BiometricCapability(
        isAvailable: false,
        isPasscodeAvailable: false,
        kind: .none,
        unavailableReason: nil
    )
    var lockOnBackground: Bool = true
    var notificationStatus: NotificationPermissionStatus = .notDetermined
    var privacyNotificationContent: Bool = false
    var appearanceMode: AppearanceMode = .system
}
