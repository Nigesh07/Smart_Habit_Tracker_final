import Foundation
import FirebaseCore
import FirebaseFirestore

final class FirestoreService {
    var database: Firestore? {
        guard FirebaseApp.app() != nil else { return nil }
        return Firestore.firestore()
    }

    func userDocument(uid: String) throws -> DocumentReference {
        guard let db = database else {
            throw AppError.missingFirebaseConfig(FirebaseConfig.shared.state.userMessage)
        }
        return db.collection(Constants.FirestoreCollections.users).document(uid)
    }

    func habitsCollection(userId: String) throws -> CollectionReference {
        try userDocument(uid: userId).collection(Constants.FirestoreCollections.habits)
    }

    func habitDocument(userId: String, habitId: String) throws -> DocumentReference {
        try habitsCollection(userId: userId).document(habitId)
    }

    func logsCollection(userId: String, habitId: String) throws -> CollectionReference {
        try habitDocument(userId: userId, habitId: habitId)
            .collection(Constants.FirestoreCollections.logs)
    }

    func logDocument(userId: String, habitId: String, dateKey: String) throws -> DocumentReference {
        try logsCollection(userId: userId, habitId: habitId).document(dateKey)
    }

    func scheduleHistoryCollection(userId: String, habitId: String) throws -> CollectionReference {
        try habitDocument(userId: userId, habitId: habitId)
            .collection(Constants.FirestoreCollections.scheduleHistory)
    }

    func lifecycleHistoryCollection(userId: String, habitId: String) throws -> CollectionReference {
        try habitDocument(userId: userId, habitId: habitId)
            .collection(Constants.FirestoreCollections.lifecycleHistory)
    }

    /// Deletes all documents inside a subcollection in bounded batches with retry support.
    func deleteSubcollectionInBatches(
        collection: CollectionReference,
        batchSize: Int = 200,
        maxRetries: Int = 2
    ) async throws {
        guard let db = database else {
            throw AppError.missingFirebaseConfig(FirebaseConfig.shared.state.userMessage)
        }

        while true {
            let snapshot = try await collection.limit(to: batchSize).getDocuments()
            if snapshot.documents.isEmpty {
                break
            }

            var attempt = 0
            while true {
                do {
                    let batch = db.batch()
                    for document in snapshot.documents {
                        batch.deleteDocument(document.reference)
                    }
                    try await batch.commit()
                    break
                } catch {
                    attempt += 1
                    if attempt > maxRetries {
                        throw error
                    }
                    try await Task.sleep(nanoseconds: UInt64(attempt) * 300_000_000)
                }
            }
        }
    }
}
