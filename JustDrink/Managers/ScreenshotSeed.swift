//
// ScreenshotSeed.swift
// JustDrink
//
// Debug-only demo data for App Store screenshots. Runs only when the app is launched with -ScreenshotSeed.
//

#if DEBUG
import Foundation
import SwiftData

@MainActor
enum ScreenshotSeed {
    static let launchArgument = "-ScreenshotSeed"

    // Replaces everything in the store with the demo data when the launch argument is present
    static func runIfRequested(container: ModelContainer) {
        guard ProcessInfo.processInfo.arguments.contains(launchArgument) else { return }
        do {
            try seed(context: container.mainContext)
        } catch {
            print("ScreenshotSeed failed: \(error)")
        }
    }

    private static func seed(context: ModelContext) throws {
        try deleteAll(DrinkRecord.self, in: context)
        try deleteAll(Container.self, in: context)
        try deleteAll(DailyGoal.self, in: context)
        try deleteAll(DailyGoalHistory.self, in: context)
        try deleteAll(ReminderSettings.self, in: context)
        try deleteAll(AppState.self, in: context)

        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        func time(daysAgo: Int, _ hour: Int, _ minute: Int) -> Date {
            let day = calendar.date(byAdding: .day, value: -daysAgo, to: today)!
            return calendar.date(bySettingHour: hour, minute: minute, second: 0, of: day)!
        }

        // Containers with tinted icons and no photos, created in picker order
        let bottle = Container(name: "Water Bottle", capacity: 500, unit: .ml, colorIndex: 0, isDefault: true)
        let desk = Container(name: "Desk Glass", capacity: 12, unit: .oz, colorIndex: 2)
        let gym = Container(name: "Gym Bottle", capacity: 32, unit: .oz, colorIndex: 4)
        let mug = Container(name: "Coffee Mug", capacity: 10, unit: .oz, colorIndex: 3)
        for (offset, container) in [bottle, desk, gym, mug].enumerated() {
            container.createdAt = time(daysAgo: 10, 9, offset)
            context.insert(container)
        }

        // An 80 oz goal, in effect since ten days ago
        context.insert(DailyGoal(amount: 80, unit: .oz))
        context.insert(DailyGoalHistory(timestamp: time(daysAgo: 10, 9, 0), goalML: 80 * 29.5735))

        // Days ago, hour, minute, container
        let drinks: [(daysAgo: Int, hour: Int, minute: Int, container: Container)] = [
            // Today: 50.9 oz, 63% of the goal
            (0, 7, 12, mug), (0, 8, 47, bottle), (0, 10, 58, desk), (0, 13, 26, desk),
            // Yesterday: 82.9 oz, 103%
            (1, 7, 5, mug), (1, 8, 40, bottle), (1, 10, 15, desk), (1, 12, 30, desk), (1, 17, 45, gym),
            // 94.7 oz, 118%
            (2, 6, 55, mug), (2, 8, 20, bottle), (2, 10, 5, desk), (2, 11, 50, bottle), (2, 14, 10, desk),
            (2, 16, 35, mug), (2, 19, 20, bottle),
            // 60.9 oz, 76%
            (3, 7, 30, mug), (3, 9, 45, desk), (3, 12, 15, bottle), (3, 15, 40, desk), (3, 18, 5, mug),
            // 87.8 oz, 109%
            (4, 7, 10, mug), (4, 9, 0, bottle), (4, 11, 25, desk), (4, 17, 30, gym), (4, 20, 10, bottle),
            // 101.8 oz, 127%
            (5, 6, 45, mug), (5, 8, 15, desk), (5, 9, 50, desk), (5, 11, 30, bottle), (5, 13, 20, desk),
            (5, 15, 5, mug), (5, 17, 40, desk), (5, 20, 0, bottle),
            // 55.8 oz, 69%
            (6, 7, 20, mug), (6, 10, 10, bottle), (6, 13, 45, desk), (6, 16, 30, bottle)
        ]
        for drink in drinks {
            context.insert(DrinkRecord(
                timestamp: time(daysAgo: drink.daysAgo, drink.hour, drink.minute),
                containerName: drink.container.name,
                capacity: drink.container.capacity,
                unit: drink.container.unit ?? .ml
            ))
        }

        // Reminders on from 8 AM to 9 PM every hour; settings only, nothing is scheduled here
        context.insert(ReminderSettings(isEnabled: true, startTime: time(daysAgo: 0, 8, 0), stopTime: time(daysAgo: 0, 21, 0), frequency: .oneHour))

        let state = AppState()
        state.selectedContainerId = bottle.id
        state.lastDrinkTimestamp = time(daysAgo: 0, 13, 26)
        context.insert(state)

        try context.save()
    }

    private static func deleteAll<Model: PersistentModel>(_ type: Model.Type, in context: ModelContext) throws {
        for model in try context.fetch(FetchDescriptor<Model>()) {
            context.delete(model)
        }
    }
}
#endif
