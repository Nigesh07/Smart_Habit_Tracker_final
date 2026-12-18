import Foundation
@testable import HabitFlow

final class MockHabitLogRepository: HabitLogRepositoryProtocol {
    var logsByKey: [String: HabitLogModel] = [:]
    var errorToThrow: Error?

    func upsertLog(userId: String, log: HabitLogModel) async throws {
        if let errorToThrow { throw errorToThrow }
        logsByKey["\(log.habitId)|\(log.dateKey)"] = log
    }

    func fetchLogs(
        userId: String,
        habitId: String,
        fromDateKey: String?,
        toDateKey: String?
    ) async throws -> [HabitLogModel] {
        if let errorToThrow { throw errorToThrow }
        return logsByKey.values.filter { $0.habitId == habitId }.sorted { $0.dateKey < $1.dateKey }
    }

    func fetchLogsPage(
        userId: String,
        habitId: String,
        pageSize: Int,
        beforeDateKey: String?
    ) async throws -> HabitLogPage {
        if let errorToThrow { throw errorToThrow }
        let logs = logsByKey.values.filter { $0.habitId == habitId }.sorted { $0.dateKey > $1.dateKey }
        return HabitLogPage(logs: Array(logs.prefix(pageSize)), lastDateKey: logs.last?.dateKey, hasMore: false)
    }

    func observeLogs(
        userId: String,
        habitId: String,
        fromDateKey: String,
        onChange: @escaping (Result<([HabitLogModel], SnapshotMetadataInfo), AppError>) -> Void
    ) -> AnyObject {
        let logs = logsByKey.values.filter { $0.habitId == habitId }.sorted { $0.dateKey < $1.dateKey }
        onChange(.success((logs, .serverSynced)))
        return NSObject()
    }

    func removeListener(_ token: AnyObject) {}
}
