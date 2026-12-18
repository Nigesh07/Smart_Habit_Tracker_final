import Foundation

#if DEBUG
enum PreviewData {
    static let sampleUser = UserModel(
        uid: "preview-user-1",
        name: "Alex Morgan",
        email: "alex@habitflow.app"
    )

    static let sampleHabits: [HabitModel] = [
        HabitModel(
            id: "preview-habit-1",
            userId: sampleUser.uid,
            title: "Morning Run",
            category: .fitness,
            frequency: .daily,
            startDate: DateHelper.addDays(-10, to: Date()),
            reminderEnabled: true,
            reminderHour: 7,
            reminderMinute: 0,
            notes: "Start the day energized"
        ),
        HabitModel(
            id: "preview-habit-2",
            userId: sampleUser.uid,
            title: "Read 20 Pages",
            category: .reading,
            frequency: .weekdays,
            startDate: DateHelper.addDays(-7, to: Date()),
            reminderEnabled: true,
            reminderHour: 21,
            reminderMinute: 0,
            notes: "Read non-fiction before sleep"
        )
    ]

    @MainActor
    static func makePreviewDependencies() -> AppDependencies {
        let deps = AppDependencies.makeProduction()
        deps.appState.currentUser = sampleUser
        deps.appState.allHabits = sampleHabits
        return deps
    }
}
#endif
