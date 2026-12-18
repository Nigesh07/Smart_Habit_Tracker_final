const { test, before, after, beforeEach } = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const {
  initializeTestEnvironment,
  assertSucceeds,
  assertFails,
} = require("@firebase/rules-unit-testing");
const { doc, getDoc, setDoc, updateDoc, deleteDoc, Timestamp } = require("firebase/firestore");

let testEnv;

before(async () => {
  const rules = fs.readFileSync(path.join(__dirname, "..", "firestore.rules"), "utf8");
  testEnv = await initializeTestEnvironment({
    projectId: "habitflow-isolation-test",
    firestore: {
      rules,
      host: "127.0.0.1",
      port: 8080,
    },
  });
});

beforeEach(async () => {
  await testEnv.clearFirestore();
});

after(async () => {
  await testEnv.cleanup();
});

test("strictly isolates User A and User B profiles, habits, logs, and history", async () => {
  const now = Timestamp.now();

  await testEnv.withSecurityRulesDisabled(async (ctx) => {
    const db = ctx.firestore();
    await setDoc(doc(db, "users/userA"), {
      uid: "userA",
      name: "User A",
      email: "a@habitflow.test",
      timeZoneIdentifier: "UTC",
      createdAt: now,
      updatedAt: now,
    });
    await setDoc(doc(db, "users/userA/habits/hA"), {
      id: "hA",
      userId: "userA",
      title: "Running",
      category: "fitness",
      frequency: "daily",
      selectedWeekdays: [1, 2, 3, 4, 5, 6, 7],
      startDate: now,
      reminderEnabled: false,
      reminderHour: 9,
      reminderMinute: 0,
      notes: "",
      isArchived: false,
      archivedAt: null,
      deletionPending: false,
      createdAt: now,
      updatedAt: now,
    });
    await setDoc(doc(db, "users/userA/habits/hA/logs/2026-12-05"), {
      habitId: "hA",
      dateKey: "2026-12-05",
      status: "completed",
      scheduledDate: now,
      completedAt: now,
      updatedAt: now,
    });
    await setDoc(doc(db, "users/userA/habits/hA/scheduleHistory/v1"), {
      frequency: "daily",
      selectedWeekdays: [1, 2, 3, 4, 5, 6, 7],
      effectiveDate: now,
    });
    await setDoc(doc(db, "users/userA/habits/hA/lifecycleHistory/e1"), {
      eventType: "created",
      effectiveDate: now,
    });
  });

  const userADb = testEnv.authenticatedContext("userA").firestore();
  const userBDb = testEnv.authenticatedContext("userB").firestore();

  // User A can read own data
  await assertSucceeds(getDoc(doc(userADb, "users/userA")));
  await assertSucceeds(getDoc(doc(userADb, "users/userA/habits/hA")));
  await assertSucceeds(getDoc(doc(userADb, "users/userA/habits/hA/logs/2026-12-05")));

  // User B cannot read, create, update, or delete User A's data
  await assertFails(getDoc(doc(userBDb, "users/userA")));
  await assertFails(getDoc(doc(userBDb, "users/userA/habits/hA")));
  await assertFails(getDoc(doc(userBDb, "users/userA/habits/hA/logs/2026-12-05")));
  await assertFails(getDoc(doc(userBDb, "users/userA/habits/hA/scheduleHistory/v1")));
  await assertFails(getDoc(doc(userBDb, "users/userA/habits/hA/lifecycleHistory/e1")));

  await assertFails(updateDoc(doc(userBDb, "users/userA/habits/hA"), { title: "Tampered" }));
  await assertFails(deleteDoc(doc(userBDb, "users/userA/habits/hA")));
  await assertFails(
    setDoc(doc(userBDb, "users/userA/habits/hB"), {
      id: "hB",
      userId: "userA",
      title: "Injected",
      category: "other",
      frequency: "daily",
      selectedWeekdays: [1, 2, 3, 4, 5, 6, 7],
      startDate: now,
      reminderEnabled: false,
      reminderHour: 9,
      reminderMinute: 0,
      notes: "",
      isArchived: false,
      archivedAt: null,
      deletionPending: false,
      createdAt: now,
      updatedAt: now,
    })
  );
});
