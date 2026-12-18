import Foundation

protocol HabitRepositoryProtocol: AnyObject {
    func createHabit(
        _ habit: HabitModel,
        initialSchedule: HabitScheduleModel,
        initialLifecycleEvent: HabitLifecycleEvent
    ) async throws
    func enqueueHabitCreation(
        _ habit: HabitModel,
        initialSchedule: HabitScheduleModel,
        initialLifecycleEvent: HabitLifecycleEvent,
        completion: @escaping (Result<Void, AppError>) -> Void
    ) throws
    func updateHabit(
        _ habit: HabitModel,
        newScheduleIfChanged: HabitScheduleModel?
    ) async throws
    func archiveHabit(userId: String, habitId: String, archivedAt: Date) async throws
    func restoreHabit(userId: String, habitId: String, restoredAt: Date) async throws
    func deleteHabitPermanently(userId: String, habitId: String) async throws
    func fetchScheduleHistory(userId: String, habitId: String) async throws -> [HabitScheduleModel]
    func fetchLifecycleHistory(userId: String, habitId: String) async throws -> [HabitLifecycleEvent]
    func observeHabits(
        userId: String,
        onChange: @escaping (Result<([HabitModel], SnapshotMetadataInfo), AppError>) -> Void
    ) -> AnyObject
    func removeListener(_ token: AnyObject)
}

extension HabitRepositoryProtocol {
    func enqueueHabitCreation(
        _ habit: HabitModel,
        initialSchedule: HabitScheduleModel,
        initialLifecycleEvent: HabitLifecycleEvent,
        completion: @escaping (Result<Void, AppError>) -> Void
    ) throws {
        Task {
            do {
                try await createHabit(
                    habit,
                    initialSchedule: initialSchedule,
                    initialLifecycleEvent: initialLifecycleEvent
                )
                completion(.success(()))
            } catch let error as AppError {
                completion(.failure(error))
            } catch {
                completion(.failure(.habitCreationFailed))
            }
        }
    }
}
