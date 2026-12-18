import Foundation

enum HabitStatus: String, CaseIterable, Codable, Identifiable, Hashable {
    case completed
    case pending
    case skipped

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .completed: return "Completed"
        case .pending: return "Pending"
        case .skipped: return "Skipped"
        }
    }

    var systemImage: String {
        switch self {
        case .completed: return "checkmark.circle.fill"
        case .pending: return "clock.fill"
        case .skipped: return "forward.fill"
        }
    }
}
