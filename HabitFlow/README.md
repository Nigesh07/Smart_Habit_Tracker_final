# HabitFlow – Smart Habit & Daily Routine Tracker

**HabitFlow** (Project 02 – Health & Productivity) is a native iPhone SwiftUI application designed to help multiple users manage their daily habits, track routine completion, preserve accurate streaks, receive scheduled reminders, and visualize progress with Swift Charts.

## Problem Statement

People struggle to stay consistent with daily routines when progress is fragmented across notes or static checklists that lack schedule awareness, historical streak protection, and multi-user data security.

## Proposed Solution & Objectives

- **Multi-User Isolation**: Firebase Authentication (`Email/Password`) + strict owner-scoped Cloud Firestore security rules (`users/{uid}/...`).
- **Biometric App Lock**: Optional Face ID / Touch ID protection using Apple's `LocalAuthentication` framework and Keychain UID binding.
- **Schedule & Lifecycle Accuracy**: Daily, Weekdays, Weekends, and Custom weekday frequencies with `scheduleHistory` and `lifecycleHistory` tracking.
- **Deterministic Daily Tracking**: Single log per habit per calendar day (`logs/{yyyy-MM-dd}`), preventing duplicate logs.
- **Real-Time Analytics**: Daily completion rings, active/longest streaks, and weekly/monthly/category charts using native **Swift Charts**.
- **Smart Local Reminders**: Per-habit and per-weekday `UserNotifications` synced with habit edits, archiving, deletion, and logout.

## Technology Stack

- **Language & UI**: Swift 5, SwiftUI (iOS 17.0+, iPhone Portrait only)
- **Architecture**: Strict MVVM + Protocol-oriented Repositories & Services
- **Backend**: Firebase Authentication & Cloud Firestore (SPM `firebase-ios-sdk`)
- **Security**: `LocalAuthentication` + iOS Keychain + Firestore Security Rules
- **Charts & Notifications**: Swift Charts + `UserNotifications`

## Architecture & Folder Structure

See [Architecture.md](Documentation/Architecture.md) and [FolderStructure.md](Documentation/FolderStructure.md).

## Installation & Firebase Configuration

1. Follow [FirebaseSetup.md](Documentation/FirebaseSetup.md) to create your Firebase project and place `GoogleService-Info.plist` in `Frontend/HabitFlow/Resources/`.
2. Open `Frontend/HabitFlow.xcodeproj` in Xcode (or regenerate it anytime using `python3 Frontend/scripts/generate_xcodeproj.py`).
3. Wait for Swift Package Manager to resolve `firebase-ios-sdk` (`FirebaseCore`, `FirebaseAuth`, `FirebaseFirestore`).
4. Select an iPhone simulator and press **Run (`Cmd + R`)**.

## Testing Instructions

See [TestingGuide.md](Documentation/TestingGuide.md) for running `HabitFlowTests` (Swift Testing), `HabitFlowUITests` (XCUIAutomation), and `Backend/Tests` (Firebase Firestore Emulator Suite).

## Known Limitations

- `GoogleService-Info.plist` is intentionally excluded from source control; users must supply their own Firebase iOS project plist to connect to a live Firebase project.
- Local notifications are limited by iOS to 64 pending scheduled requests per app (`HabitFlow` budgets up to 60 scheduled triggers).
- Backend emulator tests require Node.js, Java, and `firebase-tools` installed locally.

## Future Enhancements

- Home Screen Widgets (WidgetKit) for one-tap daily check-ins.
- iCloud / Apple Watch companion sync.
- CSV/PDF habit history export.
