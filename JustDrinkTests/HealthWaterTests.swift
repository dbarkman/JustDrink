//
// HealthWaterTests.swift
// JustDrinkTests
//
// How a drink becomes a Water sample for Apple Health, and what the Settings switch shows.
//

import Foundation
import HealthKit
import Testing
@testable import JustDrink

struct HealthWaterTests {
    private let id = UUID(uuidString: "6F1C2D9A-3B4E-4F5A-8C7D-1E2F3A4B5C6D")!
    private let time = Date(timeIntervalSince1970: 1_765_000_000)

    private func drink(_ capacity: Double, _ unit: VolumeUnit) -> HealthDrink {
        HealthDrink(id: id, timestamp: time, capacity: capacity, unit: unit)
    }

    @Test func eachUnitMapsToTheMatchingHealthUnit() {
        #expect(HealthWater.unit(for: .oz).unitString == HKUnit.fluidOunceUS().unitString)
        #expect(HealthWater.unit(for: .ml).unitString == HKUnit.literUnit(with: .milli).unitString)
        #expect(HealthWater.unit(for: .liter).unitString == HKUnit.liter().unitString)
    }

    @Test func sampleKeepsTheDrinksAmountUnitAndTime() throws {
        let sample = try #require(HealthWater.sample(for: drink(16, .oz), version: 1))
        #expect(sample.quantityType == HKQuantityType(.dietaryWater))
        #expect(sample.quantity.doubleValue(for: .fluidOunceUS()) == 16)
        #expect(sample.startDate == time)
        #expect(sample.endDate == time)
    }

    @Test(arguments: [(500.0, VolumeUnit.ml, 500.0), (1.5, VolumeUnit.liter, 1500.0), (16.0, VolumeUnit.oz, 16 * 29.5735)])
    func sampleMatchesTheAppsOwnMilliliters(capacity: Double, unit: VolumeUnit, milliliters: Double) throws {
        let sample = try #require(HealthWater.sample(for: drink(capacity, unit), version: 1))
        #expect(abs(sample.quantity.doubleValue(for: .literUnit(with: .milli)) - milliliters) < 0.01)
    }

    @Test func sampleCarriesTheDrinksSyncIdentifierAndVersion() throws {
        let sample = try #require(HealthWater.sample(for: drink(500, .ml), version: 1_765_000_000_123))
        #expect(sample.metadata?[HKMetadataKeySyncIdentifier] as? String == "justdrink.drink.\(id.uuidString)")
        #expect((sample.metadata?[HKMetadataKeySyncVersion] as? NSNumber)?.int64Value == 1_765_000_000_123)
    }

    @Test(arguments: [0.0, -250.0, Double.nan, Double.infinity])
    func amountsHealthCantHoldAreSkipped(capacity: Double) {
        #expect(HealthWater.sample(for: drink(capacity, .ml), version: 1) == nil)
    }

    @Test func laterSavesCarryHigherVersions() {
        #expect(HealthWater.syncVersion(at: Date(timeIntervalSince1970: 1.5)) == 1500)
        #expect(HealthWater.syncVersion(at: time.addingTimeInterval(0.001)) > HealthWater.syncVersion(at: time))
    }

    @Test func syncIdentifierIsStableForEachDrink() {
        #expect(HealthWater.syncIdentifier(for: id) == HealthWater.syncIdentifier(for: id))
        #expect(HealthWater.syncIdentifier(for: id) != HealthWater.syncIdentifier(for: UUID()))
    }

    @Test func recordCopiesIntoAHealthDrink() {
        let record = DrinkRecord(timestamp: time, containerName: "Desk Glass", capacity: 12, unit: .oz)
        #expect(HealthDrink(record) == HealthDrink(id: record.id, timestamp: time, capacity: 12, unit: .oz))
    }

    @Test func recordWithoutAUnitCountsAsMilliliters() {
        let record = DrinkRecord(timestamp: time, containerName: "Old Cup", capacity: 250, unit: .ml)
        record.unit = nil
        #expect(HealthDrink(record).unit == .ml)
    }
}

struct HealthStatusTests {
    @Test func noHealthOnTheDeviceIsUnavailable() {
        #expect(HealthStatus.from(isAvailable: false, isEnabled: true, authorization: .sharingAuthorized) == .unavailable)
        #expect(HealthStatus.from(isAvailable: false, isEnabled: false, authorization: .notDetermined) == .unavailable)
    }

    @Test func switchOffIsOffWhateverThePermission() {
        #expect(HealthStatus.from(isAvailable: true, isEnabled: false, authorization: .sharingAuthorized) == .off)
        #expect(HealthStatus.from(isAvailable: true, isEnabled: false, authorization: .sharingDenied) == .off)
    }

    @Test func switchOnSavesOnlyWithPermission() {
        #expect(HealthStatus.from(isAvailable: true, isEnabled: true, authorization: .sharingAuthorized) == .on)
        #expect(HealthStatus.from(isAvailable: true, isEnabled: true, authorization: .sharingDenied) == .notAllowed)
        #expect(HealthStatus.from(isAvailable: true, isEnabled: true, authorization: .notDetermined) == .notAllowed)
    }
}
