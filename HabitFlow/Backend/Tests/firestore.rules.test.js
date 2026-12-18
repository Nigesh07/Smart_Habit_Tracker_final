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
    projectId: "habitflow-rules-test",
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

function validUserPayload(uid) {
  const now = Timestamp.now();
  return {
    uid,
    name: "Alex Morgan",
    email: `${uid}@habitflow.test`,
    timeZoneIdentifier: "UTC",
    createdAt: now,
    updatedAt: now,
  };
}

function validHabitPayload(userId, habitId) {
  const now = Timestamp.now();
  return {
    id: habitId,
    userId,
    title: "Morning Run",
    category: "fitness",
    frequency: "daily",
    selectedWeekdays: [1, 2, 3, 4, 5, 6, 7],
    startDate: now,
    reminderEnabled: true,
    reminderHour: 7,
    reminderMinute: 30,
    notes: "Stay consistent",
    isArchived: false,
    archivedAt: null,
    deletionPending: false,
    createdAt: now,
    updatedAt: now,
  };
}

test("denies unauthenticated read and write", async () => {
  const unauthDb = testEnv.unauthenticatedContext().firestore();
  await assertFails(getDoc(doc(unauthDb, "users/userA")));
  await assertFails(setDoc(doc(unauthDb, "users/userA"), validUserPayload("userA")));
  await assertFails(getDoc(doc(unauthDb, "unspecified/doc1")));
});

test("allows owner to create and read profile and habits", async () => {
  const userDb = testEnv.authenticatedContext("userA").firestore();
  await assertSucceeds(setDoc(doc(userDb, "users/userA"), validUserPayload("userA")));
  await assertSucceeds(getDoc(doc(userDb, "users/userA")));

  await assertSucceeds(
    setDoc(doc(userDb, "users/userA/habits/habit1"), validHabitPayload("userA", "habit1"))
  );
  await assertSucceeds(getDoc(doc(userDb, "users/userA/habits/habit1")));
});

test("rejects invalid category, frequency, status, or mismatched identifiers", async () => {
  const userDb = testEnv.authenticatedContext("userA").firestore();
  await assertSucceeds(setDoc(doc(userDb, "users/userA"), validUserPayload("userA")));

  const badCategory = validHabitPayload("userA", "habitBadCat");
  badCategory.category = "invalid_category";
  await assertFails(setDoc(doc(userDb, "users/userA/habits/habitBadCat"), badCategory));

  const badOwner = validHabitPayload("userB", "habitWrongOwner");
  await assertFails(setDoc(doc(userDb, "users/userA/habits/habitWrongOwner"), badOwner));

  await assertSucceeds(
    setDoc(doc(userDb, "users/userA/habits/habit1"), validHabitPayload("userA", "habit1"))
  );

  // Deterministic log ID validation
  await assertSucceeds(
    setDoc(doc(userDb, "users/userA/habits/habit1/logs/2026-12-05"), {
      habitId: "habit1",
      dateKey: "2026-12-05",
      status: "completed",
      scheduledDate: Timestamp.now(),
      completedAt: Timestamp.now(),
      updatedAt: Timestamp.now(),
    })
  );

  await assertFails(
    setDoc(doc(userDb, "users/userA/habits/habit1/logs/not-a-date"), {
      habitId: "habit1",
      dateKey: "not-a-date",
      status: "completed",
      scheduledDate: Timestamp.now(),
      updatedAt: Timestamp.now(),
    })
  );

  await assertFails(
    setDoc(doc(userDb, "users/userA/habits/habit1/logs/2026-12-05"), {
      habitId: "habit1",
      dateKey: "2026-12-05",
      status: "invalid_status",
      scheduledDate: Timestamp.now(),
      updatedAt: Timestamp.now(),
    })
  );
});

test("rejects ownership modification on update", async () => {
  const userDb = testEnv.authenticatedContext("userA").firestore();
  await assertSucceeds(
    setDoc(doc(userDb, "users/userA/habits/habit1"), validHabitPayload("userA", "habit1"))
  );

  await assertFails(
    updateDoc(doc(userDb, "users/userA/habits/habit1"), {
      userId: "userB",
      updatedAt: Timestamp.now(),
    })
  );

  await assertSucceeds(deleteDoc(doc(userDb, "users/userA/habits/habit1")));
});
