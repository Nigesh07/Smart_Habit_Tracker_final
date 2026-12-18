# HabitFlow – Cloud Firestore Database Schema

## Collection Hierarchy

```text
users/
└── {userId}/
    ├── uid: String
    ├── name: String
    ├── email: String
    ├── timeZoneIdentifier: String
    ├── createdAt: Timestamp
    ├── updatedAt: Timestamp
    │
    └── habits/
        └── {habitId}/
            ├── id: String
            ├── userId: String
            ├── title: String
            ├── category: String
            ├── frequency: String
            ├── selectedWeekdays: [Int]
            ├── startDate: Timestamp
            ├── reminderEnabled: Bool
            ├── reminderHour: Int
            ├── reminderMinute: Int
            ├── notes: String
            ├── isArchived: Bool
            ├── archivedAt: Timestamp?
            ├── deletionPending: Bool
            ├── createdAt: Timestamp
            ├── updatedAt: Timestamp
            │
            ├── logs/
            │   └── {dateKey}/              # Deterministic ID: yyyy-MM-dd (e.g. 2026-12-05)
            │       ├── habitId: String
            │       ├── dateKey: String
            │       ├── status: String      # completed | pending | skipped
            │       ├── scheduledDate: Timestamp
            │       ├── completedAt: Timestamp?
            │       └── updatedAt: Timestamp
            │
            ├── scheduleHistory/
            │   └── {versionId}/
            │       ├── frequency: String
            │       ├── selectedWeekdays: [Int]
            │       └── effectiveDate: Timestamp
            │
            └── lifecycleHistory/
                └── {eventId}/
                    ├── eventType: String   # created | archived | restored
                    └── effectiveDate: Timestamp
```

## Ownership & Multi-User Isolation

- Every user document ID `{userId}` matches the authenticated Firebase UID (`request.auth.uid`).
- All habit CRUD operations, logs, schedule histories, and lifecycle histories live strictly beneath `users/{authenticatedUID}/habits/{habitId}/...`.
- `Backend/firestore.rules` enforces:
  - Unauthenticated requests are denied (`request.auth != null`).
  - Users can only read/write documents where `request.auth.uid == userId`.
  - Document fields (`uid`, `userId`, `id`, `habitId`, `dateKey`) must match path parameters and cannot be reassigned to another user.
  - Allowed enum values are validated for `category`, `frequency`, `status`, and `eventType`.
  - Any unspecified collection path is explicitly denied.

## Query Design, Scalability & Indexes

- Habit list queries order by `createdAt` on `users/{uid}/habits`.
- Recent log listeners filter by `dateKey >= lookbackStart` and order by `dateKey` on `logs`.
- Historical pagination queries order by `dateKey` descending with `.limit(to:)` cursor pagination (`start` / `whereField(isLessThan:)`).
- Because all implemented queries use single-field equality/range + ordering on a single field, Firestore's automatic single-field indexes satisfy every query without requiring composite indexes (`firestore.indexes.json` has `indexes: []`).
- **Scalability Note**: Separating `logs`, `scheduleHistory`, and `lifecycleHistory` into subcollections prevents the parent habit document from hitting Firestore's 1 MiB document size limit over multi-year tracking, and bounded lookback + paginated history keeps client reads predictable.
