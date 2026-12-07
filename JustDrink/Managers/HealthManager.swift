//
// HealthManager.swift
// JustDrink
//
// Saves drinks to Water in Apple Health. Write-only: Just Drink never reads health data.
//

import Foundation
import HealthKit
import SwiftData

// A drink as Apple Health needs it, copied off the SwiftData model so it can be handed to HealthKit
struct HealthDrink: Equatable, Sendable {
    let id: UUID
    let timestamp: Date
    let capacity: Double
    let unit: VolumeUnit
}

extension HealthDrink {
    init(_ record: DrinkRecord) {
        self.init(id: record.id, timestamp: record.timestamp, capacity: record.capacity, unit: record.unit ?? .ml)
    }
}

// How one drink becomes one Water sample
enum HealthWater {
    static let type = HKQuantityType(.dietaryWater)

    // Health finds a drink's sample by this: saving the drink again replaces its sample, and deleting removes it
    static func syncIdentifier(for id: UUID) -> String {
        "justdrink.drink.\(id.uuidString)"
    }

    // Milliseconds since 1970, so a later save carries a higher version and replaces the earlier sample
    static func syncVersion(at date: Date) -> Int64 {
        Int64((date.timeIntervalSince1970 * 1000).rounded())
    }

    // The drink's own unit, so a 16 oz bottle shows in Health as 16 fl oz and a 500 ml one as 500 mL
    static func unit(for unit: VolumeUnit) -> HKUnit {
        switch unit {
        case .oz: return .fluidOunceUS()
        case .ml: return .literUnit(with: .milli)
        case .liter: return .liter()
        }
    }

    // nil for an amount Health can't hold
    static func sample(for drink: HealthDrink, version: Int64) -> HKQuantitySample? {
        guard drink.capacity.isFinite, drink.capacity > 0 else { return nil }
        return HKQuantitySample(
            type: type,
            quantity: HKQuantity(unit: unit(for: drink.unit), doubleValue: drink.capacity),
            start: drink.timestamp,
            end: drink.timestamp,
            metadata: [
                HKMetadataKeySyncIdentifier: syncIdentifier(for: drink.id),
                HKMetadataKeySyncVersion: NSNumber(value: version)
            ]
        )
    }
}

// What the Apple Health switch in Settings shows
enum HealthStatus: Equatable {
    case unavailable  // no Health on this device (an iPad before iPadOS 17)
    case off          // the switch is off
    case on           // drinks are being saved
    case notAllowed   // the switch is on, but Health hasn't allowed Just Drink to save water

    static func from(isAvailable: Bool, isEnabled: Bool, authorization: HKAuthorizationStatus) -> HealthStatus {
        guard isAvailable else { return .unavailable }
        guard isEnabled else { return .off }
        return authorization == .sharingAuthorized ? .on : .notAllowed
    }
}

// Only the device where a drink is tapped, edited or deleted writes it to Health. Health's own iCloud sync
// carries the samples to the person's other devices, so a drink synced from another device is never written
// a second time.
final class HealthManager {
    static let shared = HealthManager()

    // Kept on each device rather than in iCloud: Health permission belongs to the device, so the switch does too
    static let enabledKey = "saveToAppleHealth"
    private static let needsCopyKey = "appleHealthNeedsCopy"
    private static let batchSize = 500

    private let store = HKHealthStore()
    private let defaults = UserDefaults.standard
    // Only touched on the main actor. Returning from Health's permission sheet can ask for a second copy
    // while the first is still running.
    private var isCopying = false

    private init() {}

    var isAvailable: Bool {
        HKHealthStore.isHealthDataAvailable()
    }

    var isEnabled: Bool {
        defaults.bool(forKey: Self.enabledKey)
    }

    var status: HealthStatus {
        let authorization = isAvailable ? store.authorizationStatus(for: HealthWater.type) : .notDetermined
        return HealthStatus.from(isAvailable: isAvailable, isEnabled: isEnabled, authorization: authorization)
    }

    // Set when the whole log should go to Health: on turning the switch on, and whenever a save is skipped or fails
    private var needsCopy: Bool {
        get { defaults.bool(forKey: Self.needsCopyKey) }
        set { defaults.set(newValue, forKey: Self.needsCopyKey) }
    }

    // Asks for permission to save water (Health shows its sheet only the first time), then copies the log
    @MainActor
    func turnOn(context: ModelContext) async {
        defaults.set(true, forKey: Self.enabledKey)
        needsCopy = true
        guard isAvailable else { return }
        do {
            try await store.requestAuthorization(toShare: [HealthWater.type], read: [])
        } catch {
            print("Apple Health permission request failed: \(error)")
        }
        await copyIfNeeded(context: context)
    }

    // Stops saving. What's already in Health stays there.
    func turnOff() {
        defaults.set(false, forKey: Self.enabledKey)
    }

    // Saves every drink in the log once saving is allowed. A drink that's already in Health is replaced by
    // the same drink, never added twice.
    @MainActor
    func copyIfNeeded(context: ModelContext) async {
        guard needsCopy, status == .on, !isCopying else { return }
        isCopying = true
        defer { isCopying = false }
        let records = (try? context.fetch(FetchDescriptor<DrinkRecord>())) ?? []
        let drinks = records.map { HealthDrink($0) }
        let saved = await write(drinks, version: HealthWater.syncVersion(at: Date()))
        if saved {
            needsCopy = false
        }
    }

    // A new or edited drink. The version is taken now, so if two edits race, the later one still wins.
    func save(_ record: DrinkRecord) {
        guard isEnabled else { return }
        guard status == .on else {
            needsCopy = true
            return
        }
        let drink = HealthDrink(record)
        let version = HealthWater.syncVersion(at: Date())
        Task {
            let saved = await write([drink], version: version)
            if !saved {
                needsCopy = true
            }
        }
    }

    // Removes deleted drinks' samples. HealthKit only ever deletes samples Just Drink saved.
    func delete(ids: [UUID]) {
        guard !ids.isEmpty, status == .on else { return }
        let predicate = HKQuery.predicateForObjects(
            withMetadataKey: HKMetadataKeySyncIdentifier,
            allowedValues: ids.map { HealthWater.syncIdentifier(for: $0) }
        )
        Task {
            do {
                _ = try await store.deleteObjects(of: HealthWater.type, predicate: predicate)
            } catch {
                print("Failed to delete drinks from Apple Health: \(error)")
            }
        }
    }

    // Saves in batches, so a long log doesn't go to Health as one huge save
    private func write(_ drinks: [HealthDrink], version: Int64) async -> Bool {
        let samples = drinks.compactMap { HealthWater.sample(for: $0, version: version) }
        do {
            for start in stride(from: 0, to: samples.count, by: Self.batchSize) {
                try await store.save(Array(samples[start..<min(start + Self.batchSize, samples.count)]))
            }
            return true
        } catch {
            print("Failed to save drinks to Apple Health: \(error)")
            return false
        }
    }
}
