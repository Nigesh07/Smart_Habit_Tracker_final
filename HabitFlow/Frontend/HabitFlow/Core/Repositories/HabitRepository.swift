import Foundation
import FirebaseFirestore

private final class HabitListenerToken {
    let registration: ListenerRegistration
    init(registration: ListenerRegistration) {
        self.registration = registration
    }
}

final class HabitRepository: HabitRepositoryProtocol {
    private let firestoreService: FirestoreService

    init(firestoreService: FirestoreService) {
        self.firestoreService = firestoreService
    }

    func createHabit(
        _ habit: HabitModel,
        initialSchedule: HabitScheduleModel,
        initialLifecycleEvent: HabitLifecycleEvent
    ) async throws {
        guard let db = firestoreService.database else {
            throw AppError.missingFirebaseConfig(FirebaseConfig.shared.state.userMessage)
        }

        do {
            let habitRef = try firestoreService.habitDocument(userId: habit.userId, habitId: habit.id)
            let scheduleRef = try firestoreService
                .scheduleHistoryCollection(userId: habit.userId, habitId: habit.id)
                .document(initialSchedule.id)
            let lifecycleRef = try firestoreService
                .lifecycleHistoryCollection(userId: habit.userId, habitId: habit.id)
                .document(initialLifecycleEvent.id)

            let batch = db.batch()
            batch.setData(encodeHabit(habit, isNew: true), forDocument: habitRef)
            batch.setData(encodeSchedule(initialSchedule), forDocument: scheduleRef)
            batch.setData(encodeLifecycle(initialLifecycleEvent), forDocument: lifecycleRef)
            try await batch.commit()
        } catch {
            throw AppError.mapFirestoreError(error, fallback: .habitCreationFailed)
        }
    }

    /// Queues the atomic write with Firestore and reports server acknowledgement asynchronously.
    /// The caller can update the UI immediately while Firebase syncs the queued write.
    func enqueueHabitCreation(
        _ habit: HabitModel,
        initialSchedule: HabitScheduleModel,
        initialLifecycleEvent: HabitLifecycleEvent,
        completion: @escaping (Result<Void, AppError>) -> Void
    ) throws {
        guard let db = firestoreService.database else {
            throw AppError.missingFirebaseConfig(FirebaseConfig.shared.state.userMessage)
        }

        do {
            let habitRef = try firestoreService.habitDocument(userId: habit.userId, habitId: habit.id)
            let scheduleRef = try firestoreService
                .scheduleHistoryCollection(userId: habit.userId, habitId: habit.id)
                .document(initialSchedule.id)
            let lifecycleRef = try firestoreService
                .lifecycleHistoryCollection(userId: habit.userId, habitId: habit.id)
                .document(initialLifecycleEvent.id)

            let batch = db.batch()
            batch.setData(encodeHabit(habit, isNew: true), forDocument: habitRef)
            batch.setData(encodeSchedule(initialSchedule), forDocument: scheduleRef)
            batch.setData(encodeLifecycle(initialLifecycleEvent), forDocument: lifecycleRef)
            batch.commit { [weak self] error in
                guard let self else {
                    completion(.failure(.habitCreationFailed))
                    return
                }
                if let error {
                    completion(.failure(AppError.mapFirestoreError(error, fallback: .habitCreationFailed)))
                } else {
                    completion(.success(()))
                }
            }
        } catch {
            throw AppError.mapFirestoreError(error, fallback: .habitCreationFailed)
        }
    }

    func updateHabit(
        _ habit: HabitModel,
        newScheduleIfChanged: HabitScheduleModel?
    ) async throws {
        guard let db = firestoreService.database else {
            throw AppError.missingFirebaseConfig(FirebaseConfig.shared.state.userMessage)
        }

        do {
            let habitRef = try firestoreService.habitDocument(userId: habit.userId, habitId: habit.id)
            let batch = db.batch()
            batch.updateData([
                Constants.FirestoreFields.title: habit.title.trimmed,
                Constants.FirestoreFields.category: habit.category.rawValue,
                Constants.FirestoreFields.frequency: habit.frequency.rawValue,
                Constants.FirestoreFields.selectedWeekdays: habit.effectiveWeekdays,
                Constants.FirestoreFields.reminderEnabled: habit.reminderEnabled,
                Constants.FirestoreFields.reminderHour: habit.reminderHour,
                Constants.FirestoreFields.reminderMinute: habit.reminderMinute,
                Constants.FirestoreFields.notes: habit.notes.trimmed,
                Constants.FirestoreFields.updatedAt: FieldValue.serverTimestamp()
            ], forDocument: habitRef)

            if let schedule = newScheduleIfChanged {
                let scheduleRef = try firestoreService
                    .scheduleHistoryCollection(userId: habit.userId, habitId: habit.id)
                    .document(schedule.id)
                batch.setData(encodeSchedule(schedule), forDocument: scheduleRef)
            }

            try await batch.commit()
        } catch {
            throw AppError.mapFirestoreError(error, fallback: .habitUpdateFailed)
        }
    }

    func archiveHabit(userId: String, habitId: String, archivedAt: Date) async throws {
        guard let db = firestoreService.database else {
            throw AppError.missingFirebaseConfig(FirebaseConfig.shared.state.userMessage)
        }

        do {
            let habitRef = try firestoreService.habitDocument(userId: userId, habitId: habitId)
            let event = HabitLifecycleEvent(eventType: .archived, effectiveDate: archivedAt)
            let lifecycleRef = try firestoreService
                .lifecycleHistoryCollection(userId: userId, habitId: habitId)
                .document(event.id)

            let batch = db.batch()
            batch.updateData([
                Constants.FirestoreFields.isArchived: true,
                Constants.FirestoreFields.archivedAt: Timestamp(date: archivedAt),
                Constants.FirestoreFields.updatedAt: FieldValue.serverTimestamp()
            ], forDocument: habitRef)
            batch.setData(encodeLifecycle(event), forDocument: lifecycleRef)
            try await batch.commit()
        } catch {
            throw AppError.mapFirestoreError(error, fallback: .habitUpdateFailed)
        }
    }

    func restoreHabit(userId: String, habitId: String, restoredAt: Date) async throws {
        guard let db = firestoreService.database else {
            throw AppError.missingFirebaseConfig(FirebaseConfig.shared.state.userMessage)
        }

        do {
            let habitRef = try firestoreService.habitDocument(userId: userId, habitId: habitId)
            let event = HabitLifecycleEvent(eventType: .restored, effectiveDate: restoredAt)
            let lifecycleRef = try firestoreService
                .lifecycleHistoryCollection(userId: userId, habitId: habitId)
                .document(event.id)

            let batch = db.batch()
            batch.updateData([
                Constants.FirestoreFields.isArchived: false,
                Constants.FirestoreFields.archivedAt: NSNull(),
                Constants.FirestoreFields.updatedAt: FieldValue.serverTimestamp()
            ], forDocument: habitRef)
            batch.setData(encodeLifecycle(event), forDocument: lifecycleRef)
            try await batch.commit()
        } catch {
            throw AppError.mapFirestoreError(error, fallback: .habitUpdateFailed)
        }
    }

    func deleteHabitPermanently(userId: String, habitId: String) async throws {
        do {
            let habitRef = try firestoreService.habitDocument(userId: userId, habitId: habitId)
            // Mark deletionPending first to block conflicting concurrent writes.
            try await habitRef.updateData([
                Constants.FirestoreFields.deletionPending: true,
                Constants.FirestoreFields.updatedAt: FieldValue.serverTimestamp()
            ])

            let logsCol = try firestoreService.logsCollection(userId: userId, habitId: habitId)
            let schedulesCol = try firestoreService.scheduleHistoryCollection(userId: userId, habitId: habitId)
            let lifecycleCol = try firestoreService.lifecycleHistoryCollection(userId: userId, habitId: habitId)

            try await firestoreService.deleteSubcollectionInBatches(collection: logsCol)
            try await firestoreService.deleteSubcollectionInBatches(collection: schedulesCol)
            try await firestoreService.deleteSubcollectionInBatches(collection: lifecycleCol)

            try await habitRef.delete()
        } catch {
            throw AppError.mapFirestoreError(error, fallback: .habitDeletionFailed)
        }
    }

    func fetchScheduleHistory(userId: String, habitId: String) async throws -> [HabitScheduleModel] {
        do {
            let col = try firestoreService.scheduleHistoryCollection(userId: userId, habitId: habitId)
            let snapshot = try await col
                .order(by: Constants.FirestoreFields.effectiveDate, descending: false)
                .getDocuments()
            return snapshot.documents.compactMap { decodeSchedule(id: $0.documentID, data: $0.data()) }
        } catch {
            throw AppError.mapFirestoreError(error, fallback: .databaseReadFailed("Unable to load schedule history."))
        }
    }

    func fetchLifecycleHistory(userId: String, habitId: String) async throws -> [HabitLifecycleEvent] {
        do {
            let col = try firestoreService.lifecycleHistoryCollection(userId: userId, habitId: habitId)
            let snapshot = try await col
                .order(by: Constants.FirestoreFields.effectiveDate, descending: false)
                .getDocuments()
            return snapshot.documents.compactMap { decodeLifecycle(id: $0.documentID, data: $0.data()) }
        } catch {
            throw AppError.mapFirestoreError(error, fallback: .databaseReadFailed("Unable to load lifecycle history."))
        }
    }

    func observeHabits(
        userId: String,
        onChange: @escaping (Result<([HabitModel], SnapshotMetadataInfo), AppError>) -> Void
    ) -> AnyObject {
        do {
            let col = try firestoreService.habitsCollection(userId: userId)
            let registration = col
                .order(by: Constants.FirestoreFields.createdAt, descending: false)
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
                    let habits = snapshot.documents.compactMap { doc in
                        self.decodeHabit(id: doc.documentID, userId: userId, data: doc.data())
                    }
                    onChange(.success((habits, metadata)))
                }
            return HabitListenerToken(registration: registration)
        } catch {
            onChange(.failure(AppError.mapFirestoreError(error)))
            return NSObject()
        }
    }

    func removeListener(_ token: AnyObject) {
        if let listenerToken = token as? HabitListenerToken {
            listenerToken.registration.remove()
        }
    }

    private func encodeHabit(_ habit: HabitModel, isNew: Bool) -> [String: Any] {
        var data: [String: Any] = [
            Constants.FirestoreFields.id: habit.id,
            Constants.FirestoreFields.userId: habit.userId,
            Constants.FirestoreFields.title: habit.title.trimmed,
            Constants.FirestoreFields.category: habit.category.rawValue,
            Constants.FirestoreFields.frequency: habit.frequency.rawValue,
            Constants.FirestoreFields.selectedWeekdays: habit.effectiveWeekdays,
            Constants.FirestoreFields.startDate: Timestamp(date: habit.startDate),
            Constants.FirestoreFields.reminderEnabled: habit.reminderEnabled,
            Constants.FirestoreFields.reminderHour: habit.reminderHour,
            Constants.FirestoreFields.reminderMinute: habit.reminderMinute,
            Constants.FirestoreFields.notes: habit.notes.trimmed,
            Constants.FirestoreFields.isArchived: habit.isArchived,
            Constants.FirestoreFields.deletionPending: habit.deletionPending,
            Constants.FirestoreFields.updatedAt: FieldValue.serverTimestamp()
        ]
        if let archivedAt = habit.archivedAt {
            data[Constants.FirestoreFields.archivedAt] = Timestamp(date: archivedAt)
        } else {
            data[Constants.FirestoreFields.archivedAt] = NSNull()
        }
        if isNew {
            data[Constants.FirestoreFields.createdAt] = FieldValue.serverTimestamp()
        }
        return data
    }

    private func decodeHabit(id: String, userId: String, data: [String: Any]) -> HabitModel? {
        guard let title = data[Constants.FirestoreFields.title] as? String else {
            return nil
        }
        let categoryRaw = data[Constants.FirestoreFields.category] as? String ?? HabitCategory.other.rawValue
        let frequencyRaw = data[Constants.FirestoreFields.frequency] as? String ?? HabitFrequency.daily.rawValue
        let weekdays = data[Constants.FirestoreFields.selectedWeekdays] as? [Int] ?? []
        let startDate = (data[Constants.FirestoreFields.startDate] as? Timestamp)?.dateValue() ?? Date()
        let reminderEnabled = data[Constants.FirestoreFields.reminderEnabled] as? Bool ?? false
        let reminderHour = data[Constants.FirestoreFields.reminderHour] as? Int ?? 9
        let reminderMinute = data[Constants.FirestoreFields.reminderMinute] as? Int ?? 0
        let notes = data[Constants.FirestoreFields.notes] as? String ?? ""
        let isArchived = data[Constants.FirestoreFields.isArchived] as? Bool ?? false
        let archivedAt = (data[Constants.FirestoreFields.archivedAt] as? Timestamp)?.dateValue()
        let deletionPending = data[Constants.FirestoreFields.deletionPending] as? Bool ?? false
        let createdAt = (data[Constants.FirestoreFields.createdAt] as? Timestamp)?.dateValue() ?? startDate
        let updatedAt = (data[Constants.FirestoreFields.updatedAt] as? Timestamp)?.dateValue() ?? createdAt

        return HabitModel(
            id: id,
            userId: data[Constants.FirestoreFields.userId] as? String ?? userId,
            title: title,
            category: HabitCategory(rawValue: categoryRaw) ?? .other,
            frequency: HabitFrequency(rawValue: frequencyRaw) ?? .daily,
            selectedWeekdays: weekdays,
            startDate: startDate,
            reminderEnabled: reminderEnabled,
            reminderHour: reminderHour,
            reminderMinute: reminderMinute,
            notes: notes,
            isArchived: isArchived,
            archivedAt: archivedAt,
            deletionPending: deletionPending,
            createdAt: createdAt,
            updatedAt: updatedAt
        )
    }

    private func encodeSchedule(_ schedule: HabitScheduleModel) -> [String: Any] {
        [
            Constants.FirestoreFields.frequency: schedule.frequency.rawValue,
            Constants.FirestoreFields.selectedWeekdays: schedule.effectiveWeekdays,
            Constants.FirestoreFields.effectiveDate: Timestamp(date: schedule.effectiveDate)
        ]
    }

    private func decodeSchedule(id: String, data: [String: Any]) -> HabitScheduleModel? {
        guard let freqRaw = data[Constants.FirestoreFields.frequency] as? String,
              let frequency = HabitFrequency(rawValue: freqRaw) else {
            return nil
        }
        let weekdays = data[Constants.FirestoreFields.selectedWeekdays] as? [Int] ?? frequency.defaultWeekdays
        let effectiveDate = (data[Constants.FirestoreFields.effectiveDate] as? Timestamp)?.dateValue() ?? Date()
        return HabitScheduleModel(
            id: id,
            frequency: frequency,
            selectedWeekdays: weekdays,
            effectiveDate: effectiveDate
        )
    }

    private func encodeLifecycle(_ event: HabitLifecycleEvent) -> [String: Any] {
        [
            Constants.FirestoreFields.eventType: event.eventType.rawValue,
            Constants.FirestoreFields.effectiveDate: Timestamp(date: event.effectiveDate)
        ]
    }

    private func decodeLifecycle(id: String, data: [String: Any]) -> HabitLifecycleEvent? {
        guard let rawType = data[Constants.FirestoreFields.eventType] as? String,
              let type = LifecycleEventType(rawValue: rawType) else {
            return nil
        }
        let effectiveDate = (data[Constants.FirestoreFields.effectiveDate] as? Timestamp)?.dateValue() ?? Date()
        return HabitLifecycleEvent(id: id, eventType: type, effectiveDate: effectiveDate)
    }
}
