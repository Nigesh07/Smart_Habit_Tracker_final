import Foundation
import FirebaseFirestore

private final class LogListenerToken {
    let registration: ListenerRegistration
    init(registration: ListenerRegistration) {
        self.registration = registration
    }
}

final class HabitLogRepository: HabitLogRepositoryProtocol {
    private let firestoreService: FirestoreService

    init(firestoreService: FirestoreService) {
        self.firestoreService = firestoreService
    }

    func upsertLog(userId: String, log: HabitLogModel) async throws {
        do {
            let ref = try firestoreService.logDocument(
                userId: userId,
                habitId: log.habitId,
                dateKey: log.dateKey
            )
            var data: [String: Any] = [
                Constants.FirestoreFields.habitId: log.habitId,
                Constants.FirestoreFields.dateKey: log.dateKey,
                Constants.FirestoreFields.status: log.status.rawValue,
                Constants.FirestoreFields.scheduledDate: Timestamp(date: log.scheduledDate),
                Constants.FirestoreFields.updatedAt: FieldValue.serverTimestamp()
            ]
            if let completedAt = log.completedAt {
                data[Constants.FirestoreFields.completedAt] = Timestamp(date: completedAt)
            } else {
                data[Constants.FirestoreFields.completedAt] = NSNull()
            }
            try await ref.setData(data)
        } catch {
            throw AppError.mapFirestoreError(error, fallback: .databaseWriteFailed("Unable to save habit progress."))
        }
    }

    func fetchLogs(
        userId: String,
        habitId: String,
        fromDateKey: String?,
        toDateKey: String?
    ) async throws -> [HabitLogModel] {
        do {
            var query: Query = try firestoreService.logsCollection(userId: userId, habitId: habitId)
            if let fromDateKey {
                query = query.whereField(Constants.FirestoreFields.dateKey, isGreaterThanOrEqualTo: fromDateKey)
            }
            if let toDateKey {
                query = query.whereField(Constants.FirestoreFields.dateKey, isLessThanOrEqualTo: toDateKey)
            }
            query = query.order(by: Constants.FirestoreFields.dateKey, descending: false)
            let snapshot = try await query.getDocuments()
            return snapshot.documents.compactMap { decodeLog(documentId: $0.documentID, habitId: habitId, data: $0.data()) }
        } catch {
            throw AppError.mapFirestoreError(error, fallback: .databaseReadFailed("Unable to load habit logs."))
        }
    }

    func fetchLogsPage(
        userId: String,
        habitId: String,
        pageSize: Int,
        beforeDateKey: String?
    ) async throws -> HabitLogPage {
        do {
            var query: Query = try firestoreService.logsCollection(userId: userId, habitId: habitId)
                .order(by: Constants.FirestoreFields.dateKey, descending: true)
            if let beforeDateKey {
                query = query.whereField(Constants.FirestoreFields.dateKey, isLessThan: beforeDateKey)
            }
            let snapshot = try await query.limit(to: pageSize + 1).getDocuments()
            let docs = snapshot.documents
            let hasMore = docs.count > pageSize
            let pageDocs = hasMore ? Array(docs.prefix(pageSize)) : docs
            let logs = pageDocs.compactMap { decodeLog(documentId: $0.documentID, habitId: habitId, data: $0.data()) }
            return HabitLogPage(logs: logs, lastDateKey: logs.last?.dateKey, hasMore: hasMore)
        } catch {
            throw AppError.mapFirestoreError(error, fallback: .databaseReadFailed("Unable to load habit history."))
        }
    }

    func observeLogs(
        userId: String,
        habitId: String,
        fromDateKey: String,
        onChange: @escaping (Result<([HabitLogModel], SnapshotMetadataInfo), AppError>) -> Void
    ) -> AnyObject {
        do {
            let col = try firestoreService.logsCollection(userId: userId, habitId: habitId)
            let registration = col
                .whereField(Constants.FirestoreFields.dateKey, isGreaterThanOrEqualTo: fromDateKey)
                .order(by: Constants.FirestoreFields.dateKey, descending: false)
                .addSnapshotListener(includeMetadataChanges: true) { [weak self] snapshot, error in
                    if let error {
                        onChange(.failure(AppError.mapFirestoreError(error)))
                        return
                    }
                    guard let self, let snapshot else {
                        onChange(.success(([], .serverSynced)))
                        return
                    }
                    let metadata = SnapshotMetadataInfo(
                        isFromCache: snapshot.metadata.isFromCache,
                        hasPendingWrites: snapshot.metadata.hasPendingWrites
                    )
                    let logs = snapshot.documents.compactMap {
                        self.decodeLog(documentId: $0.documentID, habitId: habitId, data: $0.data())
                    }
                    onChange(.success((logs, metadata)))
                }
            return LogListenerToken(registration: registration)
        } catch {
            onChange(.failure(AppError.mapFirestoreError(error)))
            return NSObject()
        }
    }

    func removeListener(_ token: AnyObject) {
        if let listenerToken = token as? LogListenerToken {
            listenerToken.registration.remove()
        }
    }

    private func decodeLog(documentId: String, habitId: String, data: [String: Any]) -> HabitLogModel? {
        guard let statusRaw = data[Constants.FirestoreFields.status] as? String,
              let status = HabitStatus(rawValue: statusRaw) else {
            return nil
        }
        let dateKey = data[Constants.FirestoreFields.dateKey] as? String ?? documentId
        let scheduledDate = (data[Constants.FirestoreFields.scheduledDate] as? Timestamp)?.dateValue()
            ?? DateHelper.date(fromDateKey: dateKey)
            ?? Date()
        let completedAt = (data[Constants.FirestoreFields.completedAt] as? Timestamp)?.dateValue()
        let updatedAt = (data[Constants.FirestoreFields.updatedAt] as? Timestamp)?.dateValue() ?? scheduledDate

        return HabitLogModel(
            habitId: data[Constants.FirestoreFields.habitId] as? String ?? habitId,
            dateKey: dateKey,
            status: status,
            scheduledDate: scheduledDate,
            completedAt: completedAt,
            updatedAt: updatedAt
        )
    }
}
