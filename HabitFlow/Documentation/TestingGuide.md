# HabitFlow – Testing Guide

## 1. Frontend Unit Tests (`HabitFlowTests`)

The `HabitFlowTests` target uses Apple's **Swift Testing** framework (`import Testing`) with protocol-based mocks (`MockAuthService`, `MockUserRepository`, `MockHabitRepository`, `MockHabitLogRepository`).

Coverage includes:
- `ValidatorsTests`: Email, password length, password confirmation, habit title, and custom weekday validation.
- `HabitScheduleTests`: Daily/weekday/weekend/custom schedules, historical schedule preservation, archive/restore lifecycle intervals, and time-zone boundary keys.
- `StreakCalculationTests`: Current streak, longest streak, pending-today preservation, skipped & missed streak breaks, unscheduled/archived exclusions.
- `DashboardViewModelTests`: Daily completion rate formula, zero-scheduled edge case, status mutations, and archive updates.
- `HabitListViewModelTests`: Case-insensitive search, category filtering, status filtering (distinguishing unscheduled from pending), sorting, and archived exclusion.
- `AddHabitViewModelTests`: Trimming, duplicate-safe saving, initial schedule & lifecycle generation, and invalid custom frequency rejection.
- `StatisticsServiceTests`: Empty-dataset zero-division protection, most consistent habit, and category distribution.

### Run via Xcode or `xcodebuild`

```bash
xcodebuild \
  -project HabitFlow/Frontend/HabitFlow.xcodeproj \
  -scheme HabitFlow \
  -destination 'platform=iOS Simulator,name=iPhone 18 Pro' \
  test
```

To run only unit tests:

```bash
xcodebuild \
  -project HabitFlow/Frontend/HabitFlow.xcodeproj \
  -scheme HabitFlow \
  -destination 'platform=iOS Simulator,name=iPhone 18 Pro' \
  -only-testing:HabitFlowTests \
  test
```

## 2. UI Tests (`HabitFlowUITests`)

`HabitFlowUITests` uses `XCUIApplication` with the `--uitesting` launch argument (active only in `#if DEBUG` builds) to deterministically test:
- `AuthenticationUITests`: Login, logout, and registration flows.
- `HabitCRUDUITests`: Adding a habit, opening details, updating completion status, editing, and permanent deletion confirmation.
- `NavigationUITests`: Navigating across all four bottom tabs (`Home`, `Habits`, `Statistics`, `Profile`).

```bash
xcodebuild \
  -project HabitFlow/Frontend/HabitFlow.xcodeproj \
  -scheme HabitFlow \
  -destination 'platform=iOS Simulator,name=iPhone 18 Pro' \
  -only-testing:HabitFlowUITests \
  test
```

## 3. Firebase Security Rules & Multi-User Isolation Tests (`Backend/Tests`)

Prerequisites: Node.js 18+, Java Runtime, and Firebase CLI (`firebase-tools`).

```bash
cd HabitFlow/Backend
npm install
npm test
```

## 4. Testing Biometrics & Local Notifications

- **Face ID / Touch ID (Simulator)**: In Simulator menu bar, choose **Features -> Face ID -> Enrolled**, then trigger **Matching Face** or **Non-matching Face** on `BiometricSetupView` or `BiometricLockView`.
- **Notifications**: Grant notification permission when prompted on habit reminder creation or in **Profile -> Settings -> Enable Notifications**. Verify scheduled delivery on a physical iPhone or simulator foreground/lock screen.
