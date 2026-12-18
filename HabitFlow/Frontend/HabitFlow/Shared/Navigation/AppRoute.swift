import Foundation

enum MainTab: Int, CaseIterable, Hashable {
    case home
    case habits
    case statistics
    case profile

    var title: String {
        switch self {
        case .home: return "Home"
        case .habits: return "Habits"
        case .statistics: return "Insights"
        case .profile: return "Profile"
        }
    }

    var systemImage: String {
        switch self {
        case .home: return "house.fill"
        case .habits: return "checklist"
        case .statistics: return "chart.bar.fill"
        case .profile: return "person.crop.circle.fill"
        }
    }
}

enum AuthRoute: Hashable {
    case register
    case forgotPassword
}

enum AppRoute: Hashable {
    case habitDetail(habitId: String)
    case dailyTracking(habitId: String?)
    case archivedHabits
    case editProfile
    case settings
}
