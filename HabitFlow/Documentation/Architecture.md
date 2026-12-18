# HabitFlow – System Architecture

## MVVM Data Flow

HabitFlow follows a strict **Model–View–ViewModel (MVVM)** architecture combined with **Repository** and **Service** abstractions injected through `AppDependencies`.

```text
SwiftUI View
     ↓
ViewModel (@MainActor ObservableObject)
     ↓
Repository / Service (Protocol-backed)
     ↓
Firebase Authentication / Cloud Firestore / Local Frameworks
     ↓
Model Data (Codable, Identifiable)
     ↓
Shared Session State (AppState) & ViewModel Update
     ↓
SwiftUI View Refresh
```

## Layer Responsibilities

### 1. Models (`Core/Models/`)
- Represent pure domain entities (`UserModel`, `HabitModel`, `HabitLogModel`, `HabitScheduleModel`, `HabitLifecycleEvent`) and reusable enums (`HabitCategory`, `HabitFrequency`, `HabitStatus`).
- Conform to `Codable`, `Identifiable`, and `Equatable`.
- Contain zero UI rendering logic and zero Firebase SDK calls.

### 2. Views (`Features/*/Views/`, `Shared/Components/`)
- Render SwiftUI UI components using centralized design tokens (`AppColors`, `AppTypography`, `AppSpacing`, `AppTheme`).
- Observe ViewModels (`@StateObject`) and shared session state (`@EnvironmentObject var appState: AppState`).
- Delegate all user actions to ViewModels; never perform Firestore CRUD operations directly.

### 3. ViewModels (`Features/*/ViewModels/`)
- Annotated with `@MainActor` for thread-safe UI state updates.
- Perform input validation via `Validators`, coordinate asynchronous `async/await` calls to repositories/services, handle loading/success/error states, and update `AppState`.

### 4. Repositories (`Core/Repositories/`, `Core/Protocols/`)
- Implement protocol interfaces (`UserRepositoryProtocol`, `HabitRepositoryProtocol`, `HabitLogRepositoryProtocol`).
- Scope every Firestore read, write, query, and snapshot listener to `users/{authenticatedUID}/...`.
- Manage bounded batches (e.g., permanent habit deletion of subcollections) and `SnapshotMetadataInfo` (`isFromCache`, `hasPendingWrites`).

### 5. Services (`Core/Services/`)
- `FirebaseAuthService`: Firebase Authentication (`register`, `signIn`, `sendPasswordReset`, `signOut`, auth state listener).
- `FirestoreService`: Shared Firestore references, offline persistence configuration, and retryable batch deletion.
- `BiometricService`: `LocalAuthentication` wrapper for Face ID, Touch ID, and device passcode fallback.
- `KeychainService`: Securely binds `biometricEnabledUID` to the iOS Keychain without storing plaintext passwords or biometric data.
- `NotificationService`: `UserNotifications` scheduler respecting iOS pending notification limits and privacy preferences.
- `HabitScheduleService`: Evaluates historical schedules (`scheduleHistory`) and archive periods (`lifecycleHistory`).
- `StreakCalculationService`: Computes current streak, longest streak, missed occurrences, and completion percentages.
- `StatisticsService`: Aggregates weekly, monthly, overall, and category metrics.

## Dependency Injection & Single Source of Truth

- `AppDependencies` wires production Firebase implementations in `AppDependencies.makeProduction()` and supports mock implementations in unit tests (`HabitFlowTests/Mocks/`).
- `AppState` serves as the single session-scoped source of truth for the authenticated user's profile, active/archived habits, daily logs, and schedule/lifecycle histories.
- `AppCoordinator` manages authentication transitions (`splash` -> `auth` -> `biometricSetup`/`biometricLock` -> `main`), attaches/removes Firestore snapshot listeners, guards against stale session callbacks using `sessionGeneration`, and tears down all listeners and local bindings during logout.
