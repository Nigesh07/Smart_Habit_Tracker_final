import Foundation

struct UserModel: Codable, Identifiable, Equatable {
    var id: String { uid }
    let uid: String
    var name: String
    var email: String
    var timeZoneIdentifier: String
    var createdAt: Date
    var updatedAt: Date

    var initials: String {
        name.initials
    }

    var timeZone: TimeZone {
        TimeZone(identifier: timeZoneIdentifier) ?? .current
    }

    init(
        uid: String,
        name: String,
        email: String,
        timeZoneIdentifier: String = TimeZone.current.identifier,
        createdAt: Date = Date(),
        updatedAt: Date = Date()
    ) {
        self.uid = uid
        self.name = name
        self.email = email
        self.timeZoneIdentifier = timeZoneIdentifier
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }
}
