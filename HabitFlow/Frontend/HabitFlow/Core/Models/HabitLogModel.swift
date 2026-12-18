import Foundation

struct HabitLogModel: Codable, Identifiable, Equatable, Hashable {
    var id: String { dateKey }
    let habitId: String
    let dateKey: String
    var status: HabitStatus
    var scheduledDate: Date
    var completedAt: Date?
    var updatedAt: Date

    init(
        habitId: String,
        dateKey: String,
        status: HabitStatus,
        scheduledDate: Date,
        completedAt: Date? = nil,
        updatedAt: Date = Date()
    ) {
        self.habitId = habitId
        self.dateKey = dateKey
        self.status = status
        self.scheduledDate = scheduledDate
        self.completedAt = completedAt
        self.updatedAt = updatedAt
    }
}
