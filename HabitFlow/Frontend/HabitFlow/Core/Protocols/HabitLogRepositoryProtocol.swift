import Foundation

struct HabitLogPage {
    let logs: [HabitLogModel]
    let lastDateKey: String?
    let hasMore: Bool
}

protocol HabitLogRepositoryProtocol: AnyObject {
    func upsertLog(userId: String, log: HabitLogModel) async throws
    func fetchLogs(
        userId: String,
        habitId: String,
        fromDateKey: String?,
        toDateKey: String?
    ) async throws -> [HabitLogModel]
    func fetchLogsPage(
        userId: String,
        habitId: String,
        pageSize: Int,
        beforeDateKey: String?
    ) async throws -> HabitLogPage
    func observeLogs(
        userId: String,
        habitId: String,
        fromDateKey: String,
        onChange: @escaping (Result<([HabitLogModel], SnapshotMetadataInfo), AppError>) -> Void
    ) -> AnyObject
    func removeListener(_ token: AnyObject)
}
