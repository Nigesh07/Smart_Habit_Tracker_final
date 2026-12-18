import Foundation

enum HabitCategory: String, CaseIterable, Codable, Identifiable, Hashable {
    case fitness
    case reading
    case mindfulness
    case hydration
    case study
    case productivity
    case sleep
    case nutrition
    case personal
    case other

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .fitness: return "Fitness"
        case .reading: return "Reading"
        case .mindfulness: return "Mindfulness"
        case .hydration: return "Hydration"
        case .study: return "Study"
        case .productivity: return "Productivity"
        case .sleep: return "Sleep"
        case .nutrition: return "Nutrition"
        case .personal: return "Personal"
        case .other: return "Other"
        }
    }

    var systemImage: String {
        switch self {
        case .fitness: return "figure.run"
        case .reading: return "book.fill"
        case .mindfulness: return "brain.head.profile"
        case .hydration: return "drop.fill"
        case .study: return "graduationcap.fill"
        case .productivity: return "checkmark.circle.fill"
        case .sleep: return "moon.stars.fill"
        case .nutrition: return "leaf.fill"
        case .personal: return "person.fill"
        case .other: return "square.grid.2x2.fill"
        }
    }
}
