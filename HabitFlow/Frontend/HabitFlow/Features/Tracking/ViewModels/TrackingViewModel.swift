import Foundation

@MainActor
final class TrackingViewModel: ObservableObject {
    @Published private(set) var model: DailyTrackingModel
    @Published var errorMessage: String?

    private let appState: AppState
    private let authService: AuthServiceProtocol
    private let habitLogRepository: HabitLogRepositoryProtocol

    init(
        appState: AppState,
        authService: AuthServiceProtocol,
        habitLogRepository: HabitLogRepositoryProtocol
    ) {
        self.appState = appState
        self.authService = authService
        self.habitLogRepository = habitLogRepository
        self.model = Self.buildModel(from: appState)
    }

    func refresh() {
        appState.refreshReferenceDateIfNeeded()
        model = Self.buildModel(from: appState)
    }

    func updateStatus(for habit: HabitModel, to status: HabitStatus) async {
        guard let userId = authService.currentUser?.uid ?? appState.currentUser?.uid else {
            errorMessage = AppError.sessionExpired.localizedDescription
            return
        }
        let today = appState.todayReferenceDate
        guard appState.isScheduled(habit, on: today) else { return }

        let timeZone = appState.activeUserTimeZone
        let dateKey = DateHelper.dateKey(for: today, timeZone: timeZone)
        let log = HabitLogModel(
            habitId: habit.id,
            dateKey: dateKey,
            status: status,
            scheduledDate: DateHelper.startOfDay(for: today, timeZone: timeZone),
            completedAt: status == .completed ? Date() : nil,
            updatedAt: Date()
        )

        var existing = appState.logsByHabitId[habit.id] ?? [:]
        let previous = existing[dateKey]
        existing[dateKey] = log
        appState.logsByHabitId[habit.id] = existing
        refresh()

        do {
            try await habitLogRepository.upsertLog(userId: userId, log: log)
        } catch {
            var reverted = appState.logsByHabitId[habit.id] ?? [:]
            if let previous {
                reverted[dateKey] = previous
            } else {
                reverted.removeValue(forKey: dateKey)
            }
            appState.logsByHabitId[habit.id] = reverted
            refresh()
            errorMessage = (error as? AppError)?.localizedDescription ?? error.localizedDescription
        }
    }

    static func buildModel(from appState: AppState) -> DailyTrackingModel {
        let today = appState.todayReferenceDate
        let timeZone = appState.activeUserTimeZone

        var scheduled: [DailyTrackingItem] = []
        var unscheduled = 0

        for habit in appState.activeHabits {
            if appState.isScheduled(habit, on: today) {
                scheduled.append(
                    DailyTrackingItem(
                        habit: habit,
                        status: appState.status(for: habit, on: today),
                        currentStreak: appState.streakMetrics(for: habit).currentStreak
                    )
                )
            } else {
                unscheduled += 1
            }
        }

        return DailyTrackingModel(
            date: today,
            formattedDate: DateHelper.displayDate(today, timeZone: timeZone),
            scheduledItems: scheduled,
            unscheduledCount: unscheduled
        )
    }
}
