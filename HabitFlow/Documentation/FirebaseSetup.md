# HabitFlow – Firebase Manual Setup Guide

Follow these exact steps to connect **HabitFlow** to your own Firebase project:

1. Open [https://console.firebase.google.com/](https://console.firebase.google.com/) in your browser.
2. Click **Create a project** (or **Add project**) and name it **HabitFlow**.
3. Inside the project overview, click **Add app** and choose **iOS** (`+` Apple icon) to register an iOS application.
4. Enter the exact bundle identifier configured in Xcode:
   `com.habitflow.app`
5. Download the generated `GoogleService-Info.plist` file.
6. Place the downloaded file at:
   `HabitFlow/Frontend/HabitFlow/Resources/GoogleService-Info.plist`
   (Note: `GoogleService-Info.plist` is excluded from Git by `.gitignore`; a reference template exists at `GoogleService-Info.plist.example`).
7. Ensure `GoogleService-Info.plist` is added to the **HabitFlow** application target in Xcode (either drag into the `Resources` group in Xcode with **Copy items if needed** and target **HabitFlow** checked, or run `python3 scripts/generate_xcodeproj.py` from `HabitFlow/Frontend/`).
8. Verify Swift Package Manager dependencies in `HabitFlow.xcodeproj`:
   - Repository: `https://github.com/firebase/firebase-ios-sdk.git`
   - Products linked to `HabitFlow`: `FirebaseCore`, `FirebaseAuth`, `FirebaseFirestore`.
9. In the Firebase Console, open **Build -> Authentication -> Sign-in method** and enable **Email/Password** authentication.
10. Open **Build -> Firestore Database** and click **Create database**.
11. Select an appropriate Cloud Firestore database region close to your users, and start in **production mode** (our `Backend/firestore.rules` will govern access).
12. Install and authenticate the Firebase CLI locally if needed:
    ```bash
    npm install -g firebase-tools
    firebase login
    ```
13. Inside `HabitFlow/Backend/`, copy `.firebaserc.example` to `.firebaserc` and replace the placeholder with your actual Firebase Project ID (or run `firebase use --add`).
14. Test Firestore security rules locally using the Firebase Emulator Suite before deploying:
    ```bash
    cd HabitFlow/Backend
    npm install
    npm test
    ```
15. After verifying your target project with `firebase use`, deploy Firestore rules and indexes:
    ```bash
    firebase deploy --only firestore:rules,firestore:indexes
    ```
    *(Do not deploy to any live project without explicit authorization.)*
16. Open `HabitFlow/Frontend/HabitFlow.xcodeproj` in Xcode.
17. Select an iPhone simulator (e.g., iPhone 18 Pro or any iOS 17.0+ iPhone simulator).
18. Build and run (`Cmd + R`) the `HabitFlow` scheme.
19. Create two separate user accounts inside the app (e.g., User A and User B).
20. Verify that each user sees only their own profile, habits, completion logs, streaks, and statistics.
