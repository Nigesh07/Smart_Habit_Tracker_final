# HabitFlow Backend (Firebase Configuration & Security Rules)

This directory contains the Firebase Cloud Firestore configuration, security rules, indexes, and automated emulator tests for **HabitFlow**. No custom backend server is used; Firebase Authentication and Cloud Firestore act as the Backend as a Service.

## Files

- `firebase.json` – Emulator and Firestore configuration.
- `.firebaserc.example` – Example Firebase project alias file (copy to `.firebaserc` locally; do not commit real project IDs unless intended).
- `firestore.rules` – Strict owner-scoped Firestore security rules enforcing multi-user isolation and schema validation.
- `firestore.indexes.json` – Firestore index configuration.
- `package.json` – Test dependencies (`@firebase/rules-unit-testing`) and npm scripts.
- `Tests/firestore.rules.test.js` – Validation and authorization rule tests.
- `Tests/user-isolation.test.js` – Cross-user isolation tests (User A vs User B).

## Running Security Rule Tests Locally

Prerequisites:
- Node.js 18+
- Java Runtime (required by Firebase Firestore Emulator)
- Firebase CLI (`npm install -g firebase-tools`)

Steps:

```bash
cd Backend
npm install
npm test
```

If the Firestore emulator is already running on `127.0.0.1:8080`:

```bash
npm run test:unit
```
