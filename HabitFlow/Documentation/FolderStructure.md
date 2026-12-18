# HabitFlow – Folder Structure

```text
HabitFlow/
├── Frontend/
│   ├── HabitFlow.xcodeproj/         # Generated Xcode project & shared scheme
│   ├── scripts/
│   │   └── generate_xcodeproj.py    # Deterministic Xcode project generator
│   ├── HabitFlow/
│   │   ├── App/                     # Entry point, AppCoordinator, AppState, AppDependencies
│   │   ├── Core/
│   │   │   ├── Configuration/       # AppConfig & safe FirebaseConfig
│   │   │   ├── Extensions/          # Date, String, and View extensions
│   │   │   ├── Models/              # Codable domain models & enums
│   │   │   ├── Protocols/           # Repository and Auth service interfaces
│   │   │   ├── Repositories/        # Firestore CRUD and snapshot listeners
│   │   │   ├── Services/            # Auth, Firestore, Biometric, Keychain, Notifications, Streaks, Stats
│   │   │   └── Utilities/           # Constants, DateHelper, Validators, AppError
│   │   ├── Features/
│   │   │   ├── Splash/              # Startup & missing Firebase setup instructions
│   │   │   ├── Authentication/      # Login, Register, ForgotPassword
│   │   │   ├── Biometric/           # BiometricSetup & BiometricLock
│   │   │   ├── Dashboard/           # Personalized daily summary & quick check-ins
│   │   │   ├── HabitList/           # Search, filter, sort, swipe actions
│   │   │   ├── AddHabit/            # HabitFormModel, AddHabitView/ViewModel
│   │   │   ├── HabitDetails/        # Metrics, Swift Charts, 28-day calendar, paginated history
│   │   │   ├── EditHabit/           # Reuses HabitFormView/HabitFormModel
│   │   │   ├── Tracking/            # Dedicated daily routine check-in screen
│   │   │   ├── Statistics/          # Weekly, monthly, and category Swift Charts
│   │   │   ├── Archive/             # Archived habits list, restore & permanent delete
│   │   │   └── Profile/             # Profile summary, EditProfile, Settings
│   │   ├── Shared/
│   │   │   ├── Components/          # Reusable UI cards, inputs, badges, progress ring
│   │   │   ├── Navigation/          # RootView, MainTabView, AppRoute
│   │   │   └── Theme/               # AppColors, AppTypography, AppSpacing, AppTheme
│   │   ├── Resources/               # Assets.xcassets (AppIcon, AccentColor, Logo) & plist example
│   │   └── PreviewContent/          # SwiftUI preview fixtures
│   ├── HabitFlowTests/              # Swift Testing unit tests & protocol mocks
│   └── HabitFlowUITests/            # XCUIAutomation UI tests
├── Backend/
│   ├── firebase.json                # Firestore rules/indexes & emulator ports
│   ├── .firebaserc.example          # Template project alias
│   ├── firestore.rules              # Strict multi-user security rules
│   ├── firestore.indexes.json       # Firestore index definitions
│   ├── package.json                 # Node test runner & @firebase/rules-unit-testing
│   ├── Tests/                       # Rules validation & User A/B isolation tests
│   └── README.md                    # Backend setup & emulator test guide
├── Documentation/                   # Architecture, schema, setup, testing & troubleshooting docs
├── .gitignore
└── README.md
```
