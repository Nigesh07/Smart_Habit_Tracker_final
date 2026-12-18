import Foundation
import FirebaseCore
import FirebaseFirestore

enum FirebaseConfigurationState: Equatable {
    case configured
    case missingConfigurationFile
    case invalidConfiguration(String)

    var isReady: Bool {
        if case .configured = self { return true }
        return false
    }

    var userMessage: String {
        switch self {
        case .configured:
            return "Firebase is configured and ready."
        case .missingConfigurationFile:
            return "GoogleService-Info.plist was not found in the application bundle. Add your Firebase iOS configuration file to Frontend/HabitFlow/Resources/GoogleService-Info.plist and ensure it is included in the HabitFlow target."
        case .invalidConfiguration(let detail):
            return "Firebase configuration is incomplete: \(detail)"
        }
    }
}

final class FirebaseConfig {
    static let shared = FirebaseConfig()

    private(set) var state: FirebaseConfigurationState = .missingConfigurationFile
    private var didConfigureFirestore = false

    private init() {}

    @discardableResult
    func configureIfPossible() -> FirebaseConfigurationState {
        if AppConfig.isUITesting {
            state = .configured
            return state
        }

        if FirebaseApp.app() != nil {
            state = .configured
            configureFirestoreIfNeeded()
            return state
        }

        guard let plistPath = Bundle.main.path(forResource: "GoogleService-Info", ofType: "plist") else {
            state = .missingConfigurationFile
            return state
        }

        guard let plistDict = NSDictionary(contentsOfFile: plistPath) as? [String: Any] else {
            state = .invalidConfiguration("Unable to read GoogleService-Info.plist.")
            return state
        }

        let requiredKeys = ["API_KEY", "GOOGLE_APP_ID", "PROJECT_ID", "BUNDLE_ID"]
        for key in requiredKeys {
            guard let value = plistDict[key] as? String,
                  !value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
                  !value.contains("REPLACE_WITH") else {
                state = .invalidConfiguration("Missing or placeholder value for \(key).")
                return state
            }
        }

        guard let options = FirebaseOptions(contentsOfFile: plistPath) else {
            state = .invalidConfiguration("FirebaseOptions could not be initialized from GoogleService-Info.plist.")
            return state
        }

        FirebaseApp.configure(options: options)
        state = .configured
        configureFirestoreIfNeeded()
        return state
    }

    private func configureFirestoreIfNeeded() {
        guard !didConfigureFirestore, FirebaseApp.app() != nil else { return }
        let db = Firestore.firestore()
        let settings = db.settings
        settings.cacheSettings = PersistentCacheSettings()
        db.settings = settings
        didConfigureFirestore = true
    }
}
