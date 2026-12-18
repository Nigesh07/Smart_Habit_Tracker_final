import Foundation
@testable import HabitFlow

final class MockHabitRepository: HabitRepositoryProtocol {
    var createdHabits: [HabitModel] = []
    var schedulesByHabitId: [String: [HabitScheduleModel]] = [:]
    var lifecyclesByHabitId: [String: [HabitLifecycleEvent]] = [:]
    var archivedHabitIds: [String] = []
    var restoredHabitIds: [String] = []
    var deletedHabitIds: [String] = []
    var errorToThrow: Error?
    var artificialDelayNanoseconds: UInt64 = 0

    func createHabit(
        _ habit: HabitModel,
        initialSchedule: HabitScheduleModel,
        initialLifecycleEvent: HabitLifecycleEvent
    ) async throws {
        if artificialDelayNanoseconds > 0 {
            try await Task.sleep(nanoseconds: artificialDelayNanoseconds)
        }
        if let errorToThrow { throw errorToThrow }
        createdHabits.append(habit)
        schedulesByHabitId[habit.id] = [initialSchedule]
        lifecyclesByHabitId[habit.id] = [initialLifecycleEvent]
    }

    func enqueueHabitCreation(
        _ habit: HabitModel,
        initialSchedule: HabitScheduleModel,
        initialLifecycleEvent: HabitLifecycleEvent,
        completion: @escaping (Result<Void, AppError>) -> Void
    ) throws {
        if let errorToThrow { throw errorToThrow }
        createdHabits.append(habit)
        schedulesByHabitId[habit.id] = [initialSchedule]
        lifecyclesByHabitId[habit.id] = [initialLifecycleEvent]
        completion(.success(()))
    }

    func updateHabit(_ habit: HabitModel, newScheduleIfChanged: HabitScheduleModel?) async throws {
        if let errorToThrow { throw errorToThrow }
        if let idx = createdHabits.firstIndex(where: { $0.id == habit.id }) {
            createdHabits[idx] = habit
        }
        if let newScheduleIfChanged {
            schedulesByHabitId[habit.id, default: []].append(newScheduleIfChanged)
        }
    }

    func archiveHabit(userId: String, habitId: String, archivedAt: Date) async throws {
        if let errorToThrow { throw errorToThrow }
        archivedHabitIds.append(habitId)
    }

    func restoreHabit(userId: String, habitId: String, restoredAt: Date) async throws {
        if let errorToThrow { throw errorToThrow }
        restoredHabitIds.append(habitId)
    }

    func deleteHabitPermanently(userId: String, habitId: String) async throws {
        if let errorToThrow { throw errorToThrow }
        deletedHabitIds.append(habitId)
        createdHabits.removeAll { $0.id == habitId }
    }

    func fetchScheduleHistory(userId: String, habitId: String) async throws -> [HabitScheduleModel] {
        schedulesByHabitId[habitId] ?? []
    }

    func fetchLifecycleHistory(userId: String, habitId: String) async throws -> [HabitLifecycleEvent] {
        lifecyclesByHabitId[habitId] ?? []
    }

    func observeHabits(
        userId: String,
        onChange: @escaping (Result<([HabitModel], SnapshotMetadataInfo), AppError>) -> Void
    ) -> AnyObject {
        onChange(.success((createdHabits.filter { $0.userId == userId }, .serverSynced)))
        return NSObject()
    }

    func removeListener(_ token: AnyObject) {}
}

final class MockNotificationService: NotificationServiceProtocol {
    var scheduledHabitIds: [String] = []
    var cancelledHabitIds: [String] = []
    var permissionGranted = true

    func getPermissionStatus() async -> NotificationPermissionStatus {
        permissionGranted ? .authorized : .denied
    }
    func requestPermission() async -> Bool { permissionGranted }
    func scheduleReminders(for habit: HabitModel, userId: String, privacyMode: Bool) async {
        scheduledHabitIds.append(habit.id)
    }
    func cancelReminders(forHabitId habitId: String, userId: String) async {
        cancelledHabitIds.append(habitId)
    }
    func cancelAllReminders(forUserId userId: String) async {}
    func cancelAllPendingNotifications() async {}
    func reconcileReminders(for habits: [HabitModel], userId: String, privacyMode: Bool) async {}
}
