//
// DataManager.swift
// JustDrink
//
// Created by David Barkman on 10/16/25.
// 
//

import Foundation
import SwiftData
import SwiftUI

class DataManager {
    static let shared = DataManager()
    
    private init() {}
    
    // Get or create app state
    func getAppState(context: ModelContext) -> AppState {
        let descriptor = FetchDescriptor<AppState>()
        do {
            let states = try context.fetch(descriptor)
            if let state = states.first {
                return state
            } else {
                let newState = AppState()
                context.insert(newState)
                try context.save()
                return newState
            }
        } catch {
            print("Failed fetching/creating AppState: \(error)")
            let fallback = AppState()
            context.insert(fallback)
            do { try context.save() } catch { print("Failed saving fallback AppState: \(error)") }
            return fallback
        }
    }
    
    // Get or create reminder settings
    func getReminderSettings(context: ModelContext) -> ReminderSettings {
        let descriptor = FetchDescriptor<ReminderSettings>()
        do {
            let settings = try context.fetch(descriptor)
            if let setting = settings.first {
                return setting
            } else {
                let newSettings = ReminderSettings()
                context.insert(newSettings)
                try context.save()
                return newSettings
            }
        } catch {
            print("Failed fetching/creating ReminderSettings: \(error)")
            let fallback = ReminderSettings()
            context.insert(fallback)
            do { try context.save() } catch { print("Failed saving fallback ReminderSettings: \(error)") }
            return fallback
        }
    }
    
    // Get daily goal (optional)
    func getDailyGoal(context: ModelContext) -> DailyGoal? {
        let descriptor = FetchDescriptor<DailyGoal>()
        do {
            let goals = try context.fetch(descriptor)
            return goals.first
        } catch {
            print("Failed fetching DailyGoal: \(error)")
            return nil
        }
    }
    
    // Create or update daily goal
    func setDailyGoal(context: ModelContext, amount: Double, unit: VolumeUnit) {
        if let existingGoal = getDailyGoal(context: context) {
            existingGoal.amount = amount
            existingGoal.unit = unit
        } else {
            let newGoal = DailyGoal(amount: amount, unit: unit)
            context.insert(newGoal)
        }
        // Snapshot current goal into history (in milliliters)
        let goalInML: Double = {
            switch unit {
            case .oz: return amount * 29.5735
            case .ml: return amount
            case .liter: return amount * 1000
            }
        }()
        context.insert(DailyGoalHistory(timestamp: Date(), goalML: goalInML))
        do {
            try context.save()
        } catch {
            print("Failed saving DailyGoal: \(error)")
        }
    }
    
    // Delete daily goal
    func deleteDailyGoal(context: ModelContext) {
        if let goal = getDailyGoal(context: context) {
            context.delete(goal)
            // Snapshot removal as 0 ML effective now
            context.insert(DailyGoalHistory(timestamp: Date(), goalML: 0))
            do {
                try context.save()
            } catch {
                print("Failed deleting DailyGoal: \(error)")
            }
        }
    }

    // Goal history lookup: return the goal that applied to a given calendar day
    // Today follows latest changes; previous days use the last snapshot at or before that day's end.
    // If no snapshot exists yet (e.g., feature added later), fall back to earliest snapshot or current goal
    func effectiveGoalML(for date: Date, context: ModelContext) -> Double? {
        let calendar = Calendar.current
        let startOfDay = calendar.startOfDay(for: date)
        let startOfNextDay = calendar.date(byAdding: .day, value: 1, to: startOfDay)!
        let descriptor = FetchDescriptor<DailyGoalHistory>(
            predicate: #Predicate { entry in
                entry.timestamp < startOfNextDay
            },
            sortBy: [SortDescriptor(\.timestamp, order: .forward)]
        )
        if let entries = try? context.fetch(descriptor), let last = entries.last {
            return last.goalML > 0 ? last.goalML : nil
        }
        // No snapshot before end of this day. Try earliest snapshot overall.
        let anyHistoryDesc = FetchDescriptor<DailyGoalHistory>(sortBy: [SortDescriptor(\.timestamp, order: .forward)])
        if let all = try? context.fetch(anyHistoryDesc), let first = all.first, first.goalML > 0 {
            return first.goalML
        }
        // Fallback: use current goal if available (keeps messages visible for legacy days)
        if let current = getDailyGoal(context: context) {
            return current.amountInML
        }
        return nil
    }
    
    // Initialize default container on first launch
    func initializeDefaultContainer(context: ModelContext) {
        let descriptor = FetchDescriptor<Container>()
        do {
            let containers = try context.fetch(descriptor)
            if containers.isEmpty {
                let defaultContainer = Container(
                    name: Self.starterName,
                    capacity: Self.starterCapacityML,
                    unit: .ml,
                    imageData: Self.starterImageData,
                    colorIndex: 0,
                    isDefault: true
                )
                context.insert(defaultContainer)
                let appState = getAppState(context: context)
                appState.selectedContainerId = defaultContainer.id
                do { try context.save() } catch { print("Failed saving default container: \(error)") }
            }
            // Always attempt to dedupe; safe and idempotent
            dedupeDefaultContainers(context: context)
        } catch {
            print("Failed initializing default container: \(error)")
        }
    }

    // The starter bottle fills an empty app. A new device seeds its own before iCloud brings the containers
    // made on another device, so once older containers arrive, a starter still exactly as seeded is a leftover
    // and goes. Containers the person made or changed always stay. Runs at launch, when the app comes back to
    // the front, and whenever the container list changes (which includes iCloud deliveries).
    func dedupeDefaultContainers(context: ModelContext) {
        let descriptor = FetchDescriptor<Container>()
        guard let allContainers = try? context.fetch(descriptor), allContainers.count > 1 else { return }
        let sorted = allContainers.sorted { lhs, rhs in
            if lhs.createdAt == rhs.createdAt {
                return lhs.id.uuidString < rhs.id.uuidString
            }
            return lhs.createdAt < rhs.createdAt
        }
        let keep = sorted[0]
        let leftovers = sorted.dropFirst().filter(isUntouchedStarter)
        guard !leftovers.isEmpty else { return }
        // If the selection points at a leftover, move it to the oldest container
        let appState = getAppState(context: context)
        if let selectedId = appState.selectedContainerId, leftovers.contains(where: { $0.id == selectedId }) {
            appState.selectedContainerId = keep.id
        }
        // Drinks logged from a leftover move to the surviving container with their name, or to none
        let leftoverIds = Set(leftovers.map(\.id))
        let survivors = sorted.filter { !leftoverIds.contains($0.id) }
        for leftover in leftovers {
            let leftoverId: UUID? = leftover.id
            let drinks = (try? context.fetch(FetchDescriptor<DrinkRecord>(predicate: #Predicate { $0.containerId == leftoverId }))) ?? []
            for drink in drinks {
                drink.containerId = containerNamed(drink.containerName, capacity: drink.capacity, unit: drink.unit, in: survivors)?.id
            }
            context.delete(leftover)
        }
        do { try context.save() } catch { print("Failed saving after dedupe: \(error)") }
    }

    // The container a drink was logged from, found by its ID. A drink logged before 1.1, or whose container is
    // gone, falls back to a container with its name; with neither, the Drink Log shows a gray icon.
    func container(for record: DrinkRecord, in containers: [Container]) -> Container? {
        if let id = record.containerId, let linked = containers.first(where: { $0.id == id }) {
            return linked
        }
        return containerNamed(record.containerName, capacity: record.capacity, unit: record.unit, in: containers)
    }

    // The container with this name, preferring one of the same size, then the oldest
    func containerNamed(_ name: String, capacity: Double, unit: VolumeUnit?, in containers: [Container]) -> Container? {
        let named = containers
            .filter { $0.name == name }
            .sorted { ($0.createdAt, $0.id.uuidString) < ($1.createdAt, $1.id.uuidString) }
        return named.first { $0.capacity == capacity && ($0.unit ?? .ml) == (unit ?? .ml) } ?? named.first
    }

    // Gives drinks without a container ID (logged before 1.1, or on a device still running 1.0) the ID of the
    // container with their name, so a later rename doesn't gray their pictures. Drinks whose container is
    // gone stay unlinked. Runs at launch and when the app comes back to the front.
    func linkDrinksToContainers(context: ModelContext) {
        let unlinked = FetchDescriptor<DrinkRecord>(predicate: #Predicate { $0.containerId == nil })
        guard let records = try? context.fetch(unlinked), !records.isEmpty,
              let containers = try? context.fetch(FetchDescriptor<Container>()), !containers.isEmpty else { return }
        var didLink = false
        for record in records {
            if let container = containerNamed(record.containerName, capacity: record.capacity, unit: record.unit, in: containers) {
                record.containerId = container.id
                didLink = true
            }
        }
        if didLink {
            do { try context.save() } catch { print("Failed saving drink links: \(error)") }
        }
    }

    // A seeded starter nobody has changed: today's "Water Bottle", or "Costco Water" from builds before 1.0
    private func isUntouchedStarter(_ container: Container) -> Bool {
        container.isDefault
            && Self.starterNames.contains(container.name)
            && container.capacity == Self.starterCapacityML
            && (container.unit ?? .ml) == .ml
            && container.colorIndex == 0
            && container.imageData == Self.starterImageData
    }

    private static let starterName = "Water Bottle"
    private static let starterNames: Set<String> = [starterName, "Costco Water"]
    private static let starterCapacityML: Double = 500
    // The starter's photo, if the asset catalog has a "defaultBottle" image (it doesn't, so starters have none)
    private static let starterImageData: Data? = UIImage(named: "defaultBottle")?.jpegData(compressionQuality: 0.8)

    // Non-blocking initializer that runs on a background context to avoid UI stalls on first launch
    func initializeDefaultContainerAsync(container: ModelContainer) {
        Task.detached(priority: .background) { [weak self] in
            let bgContext = ModelContext(container)
            bgContext.autosaveEnabled = false
            self?.initializeDefaultContainer(context: bgContext)
        }
    }
    
    // Get today's drink records
    func getTodaysDrinks(context: ModelContext) -> [DrinkRecord] {
        let calendar = Calendar.current
        let startOfDay = calendar.startOfDay(for: Date())
        let endOfDay = calendar.date(byAdding: .day, value: 1, to: startOfDay)!
        
        let descriptor = FetchDescriptor<DrinkRecord>(
            predicate: #Predicate { record in
                record.timestamp >= startOfDay && record.timestamp < endOfDay
            },
            sortBy: [SortDescriptor(\.timestamp, order: .reverse)]
        )
        
        do {
            return try context.fetch(descriptor)
        } catch {
            print("Failed fetching today's drinks: \(error)")
            return []
        }
    }
    
    // Calculate today's total in milliliters
    func getTodaysTotalInML(context: ModelContext) -> Double {
        let todaysDrinks = getTodaysDrinks(context: context)
        return todaysDrinks.reduce(0) { $0 + $1.capacityInML }
    }
    
    // Format volume for display based on locale
    func formatVolumeForDisplay(_ volumeInML: Double) -> String {
        let parts = volumeParts(volumeInML)
        return "\(parts.value) \(parts.unit)"
    }

    // The same display volume split into number and unit, for the big readout on the main screen.
    // Ounces only where US customary units are the norm; the UK and everywhere else count water in liters.
    // Numbers follow the person's own format and drop trailing zeros: "1.5 L" in the US, "1,5 L" in Germany.
    func volumeParts(_ volumeInML: Double) -> (value: String, unit: String) {
        if Locale.current.measurementSystem == .us {
            let ounces = volumeInML / 29.5735
            return (ounces.formatted(.number.precision(.fractionLength(0))), "oz")
        } else {
            let liters = volumeInML / 1000.0
            return (liters.formatted(.number.precision(.fractionLength(0...3))), "L")
        }
    }
    
    // Get all drink records grouped by day
    func getDrinkRecordsGroupedByDay(context: ModelContext) -> [(date: Date, records: [DrinkRecord], totalML: Double)] {
        let descriptor = FetchDescriptor<DrinkRecord>(
            sortBy: [SortDescriptor(\.timestamp, order: .reverse)]
        )
        
        do {
            let allRecords = try context.fetch(descriptor)
            let calendar = Calendar.current
            let grouped = Dictionary(grouping: allRecords) { record in
                calendar.startOfDay(for: record.timestamp)
            }
            
            return grouped.map { date, records in
                let total = records.reduce(0) { $0 + $1.capacityInML }
                return (date: date, records: records, totalML: total)
            }.sorted { $0.date > $1.date }
        } catch {
            print("Failed fetching grouped drink records: \(error)")
            return []
        }
    }
    
    // Get rainbow colors for default containers
    func getContainerColor(index: Int) -> Color {
        let colors = Theme.containerColors
        return colors[index % colors.count]
    }
}

