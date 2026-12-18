# HabitFlow – Application Workflows

## 1. Launch & Configuration Check
1. `HabitFlowApp` initializes `AppDependencies` and `AppCoordinator`.
2. `AppCoordinator.start()` invokes `FirebaseConfig.shared.configureIfPossible()`.
3. If `GoogleService-Info.plist` is missing or contains placeholder values, `RootView` presents `SplashView` with clear setup instructions instead of crashing.
4. Otherwise, `FirebaseAuthService.observeAuthState` checks the active Firebase session.

## 2. Registration Workflow
1. User navigates to `RegisterView` and enters Full Name, Email, Password, and Confirmation.
2. `RegisterViewModel` validates all inputs via `Validators` and prevents duplicate submissions.
3. `FirebaseAuthService.register` creates the Firebase Auth user and returns the UID.
4. `UserRepository.createUserProfile` saves `users/{uid}` in Firestore. If profile creation fails, the partial session is rolled back safely.
5. `AppCoordinator` offers `BiometricSetupView` if biometrics are available, then navigates to `MainTabView`.

## 3. Login & Returning User Biometric Workflow
- **Signed-Out User**: Enters email/password on `LoginView` -> Firebase Authentication -> optional Biometric Setup (first session on device) -> Dashboard.
- **Returning Authenticated User**: Existing Firebase session detected -> `BiometricLockView` verifies Face ID / Touch ID (with device passcode or email/password fallback) and validates the Keychain-bound UID matches the active Firebase UID -> Dashboard.
- **Background Re-Lock**: When returning from `.background` to `.active`, `AppCoordinator.handleScenePhase` re-locks the app if biometric protection and background lock policy are enabled.

## 4. Habit Creation Workflow
1. User taps Add Habit -> fills `HabitFormView` (title, category, frequency, weekdays, start date, reminder, notes).
2. `AddHabitViewModel` validates inputs, trims whitespace, generates a UUID, and writes a Firestore batch containing:
   - `users/{uid}/habits/{habitId}`
   - `scheduleHistory/{versionId}`
   - `lifecycleHistory/{eventId}` (`created`)
3. If reminders are enabled, `NotificationService` requests permission and schedules local triggers.
4. `AppState` updates immediately, refreshing Dashboard, Habit List, and Statistics.

## 5. Daily Tracking Workflow
1. Dashboard and Daily Tracking display habits scheduled for the current calendar date (`yyyy-MM-dd` in the user's time zone).
2. Unscheduled habits are excluded from Pending counts and cannot be toggled on unscheduled days.
3. Selecting Completed, Pending, or Skipped upserts the deterministic document `users/{uid}/habits/{habitId}/logs/{yyyy-MM-dd}`.
4. `StreakCalculationService` and `StatisticsService` recalculate streaks and completion rates immediately.

## 6. Editing, Archiving, Restoring & Permanent Deletion
- **Editing**: Reuses `HabitFormView`. Updates the habit document while preserving ID, `createdAt`, and logs. If frequency or weekdays changed, appends a new `scheduleHistory` entry effective from today so past streak math remains accurate. Reschedules reminders.
- **Archiving**: Marks `isArchived = true`, records `archivedAt`, appends an `archived` `lifecycleHistory` event, and cancels reminders while preserving history.
- **Restoring**: Performed from `ArchivedHabitsView`. Sets `isArchived = false`, clears `archivedAt`, appends a `restored` lifecycle event, and reschedules reminders if enabled.
- **Permanent Deletion**: Prompts confirmation, sets `deletionPending = true` to block conflicting writes, cancels notifications, deletes `logs`, `scheduleHistory`, and `lifecycleHistory` subcollections in bounded retryable batches, and deletes the parent habit document.

## 7. Logout Workflow
1. User confirms Logout in Profile or Settings.
2. `AppCoordinator.signOut()` immediately locks protected views (`flow = .auth`), removes all Firestore snapshot listeners, cancels active tasks, resets `AppState`, clears Keychain biometric bindings, signs out of Firebase Auth, and cancels the user's scheduled local notifications.
