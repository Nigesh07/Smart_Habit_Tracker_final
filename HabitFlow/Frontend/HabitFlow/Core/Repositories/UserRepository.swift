import Foundation
import FirebaseFirestore

private final class FirestoreListenerToken {
    let registration: ListenerRegistration
    init(registration: ListenerRegistration) {
        self.registration = registration
    }
}

final class UserRepository: UserRepositoryProtocol {
    private let firestoreService: FirestoreService

    init(firestoreService: FirestoreService) {
        self.firestoreService = firestoreService
    }

    func createUserProfile(_ user: UserModel) async throws {
        do {
            let ref = try firestoreService.userDocument(uid: user.uid)
            let data: [String: Any] = [
                Constants.FirestoreFields.uid: user.uid,
                Constants.FirestoreFields.name: user.name.trimmed,
                Constants.FirestoreFields.email: user.email.trimmed,
                Constants.FirestoreFields.timeZoneIdentifier: user.timeZoneIdentifier,
                Constants.FirestoreFields.createdAt: FieldValue.serverTimestamp(),
                Constants.FirestoreFields.updatedAt: FieldValue.serverTimestamp()
            ]
            try await ref.setData(data)
        } catch {
            throw AppError.mapFirestoreError(error, fallback: .databaseWriteFailed("Unable to create user profile."))
        }
    }

    func fetchUserProfile(uid: String) async throws -> UserModel? {
        do {
            let ref = try firestoreService.userDocument(uid: uid)
            let snapshot = try await ref.getDocument()
            guard snapshot.exists, let data = snapshot.data() else {
                return nil
            }
            return decodeUser(uid: snapshot.documentID, data: data)
        } catch {
            throw AppError.mapFirestoreError(error, fallback: .databaseReadFailed("Unable to load user profile."))
        }
    }

    func updateUserName(uid: String, name: String) async throws {
        do {
            let ref = try firestoreService.userDocument(uid: uid)
            try await ref.updateData([
                Constants.FirestoreFields.name: name.trimmed,
                Constants.FirestoreFields.updatedAt: FieldValue.serverTimestamp()
            ])
        } catch {
            throw AppError.mapFirestoreError(error, fallback: .databaseWriteFailed("Unable to update profile name."))
        }
    }

    func updateUserTimeZone(uid: String, timeZoneIdentifier: String) async throws {
        do {
            let ref = try firestoreService.userDocument(uid: uid)
            try await ref.updateData([
                Constants.FirestoreFields.timeZoneIdentifier: timeZoneIdentifier,
                Constants.FirestoreFields.updatedAt: FieldValue.serverTimestamp()
            ])
        } catch {
            throw AppError.mapFirestoreError(error, fallback: .databaseWriteFailed("Unable to update time zone."))
        }
    }

    func observeUserProfile(
        uid: String,
        onChange: @escaping (Result<(UserModel?, SnapshotMetadataInfo), AppError>) -> Void
    ) -> AnyObject {
        do {
            let ref = try firestoreService.userDocument(uid: uid)
            let registration = ref.addSnapshotListener(includeMetadataChanges: true) { [weak self] snapshot, error in
                if let error {
                    onChange(.failure(AppError.mapFirestoreError(error)))
                    return
                }
                guard let self, let snapshot else {
                    onChange(.success((nil, .serverSynced)))
                    return
                }
                let metadata = SnapshotMetadataInfo(
                    isFromCache: snapshot.metadata.isFromCache,
                    hasPendingWrites: snapshot.metadata.hasPendingWrites
                )
                guard snapshot.exists, let data = snapshot.data() else {
                    onChange(.success((nil, metadata)))
                    return
                }
                onChange(.success((self.decodeUser(uid: snapshot.documentID, data: data), metadata)))
            }
            return FirestoreListenerToken(registration: registration)
        } catch {
            onChange(.failure(AppError.mapFirestoreError(error)))
            return NSObject()
        }
    }

    func removeListener(_ token: AnyObject) {
        if let listenerToken = token as? FirestoreListenerToken {
            listenerToken.registration.remove()
        }
    }

    private func decodeUser(uid: String, data: [String: Any]) -> UserModel {
        let name = data[Constants.FirestoreFields.name] as? String ?? ""
        let email = data[Constants.FirestoreFields.email] as? String ?? ""
        let timeZoneId = data[Constants.FirestoreFields.timeZoneIdentifier] as? String ?? TimeZone.current.identifier
        let createdAt = (data[Constants.FirestoreFields.createdAt] as? Timestamp)?.dateValue() ?? Date()
        let updatedAt = (data[Constants.FirestoreFields.updatedAt] as? Timestamp)?.dateValue() ?? createdAt
        return UserModel(
            uid: uid,
            name: name,
            email: email,
            timeZoneIdentifier: timeZoneId,
            createdAt: createdAt,
            updatedAt: updatedAt
        )
    }
}
