import Foundation

enum HabitStatusFilter: String, CaseIterable, Identifiable {
    case all
    case completedToday
    case pendingToday
    case skippedToday

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .all: return "All Habits"
        case .completedToday: return "Completed Today"
        case .pendingToday: return "Pending Today"
        case .skippedToday: return "Skipped Today"
        }
    }
}

enum HabitSortOption: String, CaseIterable, Identifiable {
    case nameAscending
    case createdNewest
    case streakHighest

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .nameAscending: return "Name (A–Z)"
        case .createdNewest: return "Newest First"
        case .streakHighest: return "Highest Streak"
        }
    }
}

struct HabitFilterModel: Equatable {
    var searchText: String = ""
    var selectedCategory: HabitCategory? = nil
    var statusFilter: HabitStatusFilter = .all
    var sortOption: HabitSortOption = .createdNewest
}
