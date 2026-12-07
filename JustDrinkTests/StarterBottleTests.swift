//
// StarterBottleTests.swift
// JustDrinkTests
//
// The clean-up that removes a new device's starter bottle once older containers arrive from iCloud.
//

import Foundation
import SwiftData
import Testing
@testable import JustDrink

@MainActor
struct StarterBottleTests {
    private let modelContainer: ModelContainer
    private var context: ModelContext { modelContainer.mainContext }

    init() throws {
        modelContainer = try ModelContainer(
            for: Container.self, AppState.self, DrinkRecord.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none)
        )
    }

    // A container made at the given second, like one created on some device and synced here
    @discardableResult
    private func add(_ name: String, capacity: Double = 500, unit: VolumeUnit = .ml, starter: Bool = false,
                     at seconds: TimeInterval, photo: Data? = nil, colorIndex: Int = 0) -> Container {
        let container = Container(name: name, capacity: capacity, unit: unit, imageData: photo,
                                  colorIndex: colorIndex, isDefault: starter)
        container.createdAt = Date(timeIntervalSince1970: seconds)
        context.insert(container)
        return container
    }

    private func remaining() throws -> [Container] {
        try context.fetch(FetchDescriptor<Container>(sortBy: [SortDescriptor(\.createdAt)]))
    }

    private func cleanUp() {
        DataManager.shared.dedupeDefaultContainers(context: context)
    }

    @Test func aNewerStarterGoesWhenAnOlderOneArrives() throws {
        let older = add("Water Bottle", starter: true, at: 10)
        add("Water Bottle", starter: true, at: 20)
        cleanUp()
        #expect(try remaining().map(\.id) == [older.id])
    }

    @Test func aStarterGoesWhenOlderContainersArrive() throws {
        add("Big Cup", capacity: 20, unit: .oz, at: 10)
        add("Water Bottle", starter: true, at: 20)
        cleanUp()
        #expect(try remaining().map(\.name) == ["Big Cup"])
    }

    @Test func theStarterFromBuildsBefore1_0CountsToo() throws {
        add("Costco Water", starter: true, at: 10)
        add("Water Bottle", starter: true, at: 20)
        add("Costco Water", starter: true, at: 30)
        cleanUp()
        #expect(try remaining().map(\.name) == ["Costco Water"])
    }

    @Test func aStarterThePersonChangedStays() throws {
        add("Big Cup", capacity: 20, unit: .oz, at: 10)
        add("My Bottle", starter: true, at: 20)
        add("Water Bottle", capacity: 750, starter: true, at: 30)
        add("Water Bottle", unit: .oz, starter: true, at: 40)
        add("Water Bottle", starter: true, at: 50, photo: Data([1, 2, 3]))
        add("Water Bottle", starter: true, at: 60, colorIndex: 3)
        cleanUp()
        #expect(try remaining().count == 6)
    }

    @Test func theOldestStarterStays() throws {
        add("Water Bottle", starter: true, at: 10)
        add("Big Cup", capacity: 20, unit: .oz, at: 20)
        add("Desk Glass", capacity: 12, unit: .oz, at: 30)
        cleanUp()
        #expect(try remaining().map(\.name) == ["Water Bottle", "Big Cup", "Desk Glass"])
    }

    @Test func containersThePersonMadeNeverGo() throws {
        add("Water Bottle", at: 10)
        add("Water Bottle", at: 20)
        cleanUp()
        #expect(try remaining().count == 2)
    }

    @Test func aLoneStarterStays() throws {
        add("Water Bottle", starter: true, at: 10)
        cleanUp()
        #expect(try remaining().count == 1)
    }

    @Test func theSelectionMovesOffARemovedStarter() throws {
        let bigCup = add("Big Cup", capacity: 20, unit: .oz, at: 10)
        let starter = add("Water Bottle", starter: true, at: 20)
        let state = AppState()
        state.selectedContainerId = starter.id
        context.insert(state)
        cleanUp()
        #expect(state.selectedContainerId == bigCup.id)
    }

    @Test func drinksFromARemovedStarterMoveToTheOneThatStays() throws {
        let older = add("Water Bottle", starter: true, at: 10)
        let newer = add("Water Bottle", starter: true, at: 20)
        let drink = DrinkRecord(timestamp: Date(), containerName: "Water Bottle", capacity: 500, unit: .ml,
                                containerId: newer.id)
        context.insert(drink)
        cleanUp()
        #expect(drink.containerId == older.id)
    }

    @Test func drinksFromARemovedStarterWithNoNamesakeGoUnlinked() throws {
        add("Big Cup", capacity: 20, unit: .oz, at: 10)
        let starter = add("Water Bottle", starter: true, at: 20)
        let drink = DrinkRecord(timestamp: Date(), containerName: "Water Bottle", capacity: 500, unit: .ml,
                                containerId: starter.id)
        context.insert(drink)
        cleanUp()
        #expect(drink.containerId == nil)
    }
}
