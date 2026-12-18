import SwiftUI

struct MainTabView: View {
    let dependencies: AppDependencies
    @State private var selectedTab: MainTab = .home

    var body: some View {
        TabView(selection: $selectedTab) {
            NavigationStack {
                DashboardView(dependencies: dependencies)
                    .navigationDestination(for: AppRoute.self) { route in
                        destinationView(for: route)
                    }
            }
            .tabItem {
                Label(MainTab.home.title, systemImage: MainTab.home.systemImage)
            }
            .tag(MainTab.home)

            NavigationStack {
                HabitListView(dependencies: dependencies)
                    .navigationDestination(for: AppRoute.self) { route in
                        destinationView(for: route)
                    }
            }
            .tabItem {
                Label(MainTab.habits.title, systemImage: MainTab.habits.systemImage)
            }
            .tag(MainTab.habits)

            NavigationStack {
                StatisticsView(dependencies: dependencies)
                    .navigationDestination(for: AppRoute.self) { route in
                        destinationView(for: route)
                    }
            }
            .tabItem {
                Label(MainTab.statistics.title, systemImage: MainTab.statistics.systemImage)
            }
            .tag(MainTab.statistics)

            NavigationStack {
                ProfileView(dependencies: dependencies)
                    .navigationDestination(for: AppRoute.self) { route in
                        destinationView(for: route)
                    }
            }
            .tabItem {
                Label(MainTab.profile.title, systemImage: MainTab.profile.systemImage)
            }
            .tag(MainTab.profile)
        }
        .tint(AppColors.primary)
        .toolbarBackground(AppColors.cardBackground, for: .tabBar)
        .toolbarBackground(.visible, for: .tabBar)
    }

    @ViewBuilder
    private func destinationView(for route: AppRoute) -> some View {
        switch route {
        case .habitDetail(let habitId):
            HabitDetailView(habitId: habitId, dependencies: dependencies)
        case .dailyTracking:
            TrackingView(dependencies: dependencies)
        case .archivedHabits:
            ArchivedHabitsView(dependencies: dependencies)
        case .editProfile:
            EditProfileView(dependencies: dependencies)
        case .settings:
            SettingsView(dependencies: dependencies)
        }
    }
}
