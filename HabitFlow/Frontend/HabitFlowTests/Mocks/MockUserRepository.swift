import Foundation
@testable import HabitFlow

final class MockUserRepository: UserRepositoryProtocol {
    var usersByUID: [String: UserModel] = [:]
    var errorToThrow: Error?

    func createUserProfile(_ user: UserModel) async throws {
        if let errorToThrow { throw errorToThrow }
        usersByUID[user.uid] = user
    }

    func fetchUserProfile(uid: String) async throws -> UserModel? {
        if let errorToThrow { throw errorToThrow }
        return usersByUID[uid]
    }

    func updateUserName(uid: String, name: String) async throws {
        if let errorToThrow { throw errorToThrow }
        usersByUID[uid]?.name = name
    }

    func updateUserTimeZone(uid: String, timeZoneIdentifier: String) async throws {
        if let errorToThrow { throw errorToThrow }
        usersByUID[uid]?.timeZoneIdentifier = timeZoneIdentifier
    }

    func observeUserProfile(
        uid: String,
        onChange: @escaping (Result<(UserModel?, SnapshotMetadataInfo), AppError>) -> Void
    ) -> AnyObject {
        onChange(.success((usersByUID[uid], .serverSynced)))
        return NSObject()
    }

    func removeListener(_ token: AnyObject) {}
}
