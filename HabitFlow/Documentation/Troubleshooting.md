# HabitFlow – Troubleshooting Guide

## 1. Missing `GoogleService-Info.plist` Screen at Launch
- **Symptom**: App launches into the "Firebase Setup Required" screen instead of Login.
- **Cause**: `GoogleService-Info.plist` has not been added to `HabitFlow/Frontend/HabitFlow/Resources/` or is not included in the `HabitFlow` target resources, or still contains `REPLACE_WITH_...` placeholder values.
- **Fix**: Download your real `GoogleService-Info.plist` from Firebase Console, copy it to `HabitFlow/Frontend/HabitFlow/Resources/GoogleService-Info.plist`, and re-run `python3 scripts/generate_xcodeproj.py` (or add it to the `HabitFlow` target in Xcode).

## 2. Swift Package Manager Resolution Fails
- **Symptom**: Xcode reports missing `FirebaseCore`, `FirebaseAuth`, or `FirebaseFirestore` modules.
- **Fix**:
  1. Ensure internet access to `https://github.com/firebase/firebase-ios-sdk.git`.
  2. Run **File -> Packages -> Reset Package Caches** in Xcode, or via terminal:
     ```bash
     xcodebuild -project HabitFlow/Frontend/HabitFlow.xcodeproj -resolvePackageDependencies
     ```

## 3. Firestore `PERMISSION_DENIED` Errors
- **Symptom**: Creating a profile or habit fails with `"You do not have permission to access this data."`
- **Causes**:
  - Firestore rules (`Backend/firestore.rules`) were not deployed or the Firebase database is still locked down.
  - Document fields (`uid`, `userId`, `id`, `category`, `frequency`, `status`) do not satisfy rule validation.
- **Fix**: Verify `Backend/firestore.rules` is deployed to your Firebase project and that you are signed in with Firebase Auth.

## 4. Biometric Authentication Unavailable in Simulator
- **Symptom**: Face ID toggle is disabled or `BiometricSetupView` is skipped.
- **Fix**: In the iOS Simulator, open **Features -> Face ID -> Enrolled** and restart the app.

## 5. Regenerating the Xcode Project After Adding Files
If you add or move Swift files on disk:
```bash
cd HabitFlow/Frontend
python3 scripts/generate_xcodeproj.py
```
