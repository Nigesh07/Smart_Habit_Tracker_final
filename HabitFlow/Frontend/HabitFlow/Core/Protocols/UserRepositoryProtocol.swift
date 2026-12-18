import Foundation

struct SnapshotMetadataInfo: Equatable {
    let isFromCache: Bool
    let hasPendingWrites: Bool

    static let serverSynced = SnapshotMetadataInfo(isFromCache: false, hasPendingWrites: false)
}

protocol UserRepositoryProtocol: AnyObject {
    func createUserProfile(_ user: UserModel) async throws
    func fetchUserProfile(uid: String) async throws -> UserModel?
    func updateUserName(uid: String, name: String) async throws
    func updateUserTimeZone(uid: String, timeZoneIdentifier: String) async throws
    func observeUserProfile(
        uid: String,
        onChange: @escaping (Result<(UserModel?, SnapshotMetadataInfo), AppError>) -> Void
    ) -> AnyObject
    func removeListener(_ token: AnyObject)
}
