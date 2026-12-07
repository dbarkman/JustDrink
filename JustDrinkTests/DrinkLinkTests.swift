//
// DrinkLinkTests.swift
// JustDrinkTests
//
// How a drink in the Drink Log finds the container it was logged from, so its picture survives a rename.
//

import Foundation
import SwiftData
import Testing
@testable import JustDrink

@MainActor
struct DrinkLinkTests {
    private let modelContainer: ModelContainer
    private var context: ModelContext { modelContainer.mainContext }

    init() throws {
        modelContainer = try ModelContainer(
            for: Container.self, AppState.self, DrinkRecord.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none)
        )
    }

    @discardableResult
    private func addContainer(_ name: String, capacity: Double = 500, unit: VolumeUnit = .ml,
                              at seconds: TimeInterval = 0) -> Container {
        let container = Container(name: name, capacity: capacity, unit: unit)
        container.createdAt = Date(timeIntervalSince1970: seconds)
        context.insert(container)
        return container
    }

    // A drink logged from a container, or with no container ID like one logged before 1.1
    private func addDrink(_ name: String, capacity: Double = 500, unit: VolumeUnit = .ml,
                          from container: Container? = nil) -> DrinkRecord {
        let drink = DrinkRecord(timestamp: Date(), containerName: name, capacity: capacity, unit: unit,
                                containerId: container?.id)
        context.insert(drink)
        return drink
    }

    private func pictureContainer(for drink: DrinkRecord) throws -> Container? {
        DataManager.shared.container(for: drink, in: try context.fetch(FetchDescriptor<Container>()))
    }

    private func link() {
        DataManager.shared.linkDrinksToContainers(context: context)
    }

    @Test func aDrinkKeepsItsPictureAfterARename() throws {
        let bottle = addContainer("Costco Water")
        let drink = addDrink("Costco Water", from: bottle)
        bottle.name = "Big Bottle"
        #expect(try pictureContainer(for: drink)?.id == bottle.id)
    }

    @Test func anOldDrinkIsLinkedByName() throws {
        let bottle = addContainer("Costco Water")
        let drink = addDrink("Costco Water")
        link()
        #expect(drink.containerId == bottle.id)
    }

    @Test func anOldDrinkKeepsItsPictureAfterARenameOnceLinked() throws {
        let bottle = addContainer("Costco Water")
        let drink = addDrink("Costco Water")
        link()
        bottle.name = "Big Bottle"
        #expect(try pictureContainer(for: drink)?.id == bottle.id)
    }

    @Test func linkingPrefersAContainerOfTheSameSize() throws {
        addContainer("Cup", capacity: 8, unit: .oz, at: 10)
        let big = addContainer("Cup", capacity: 16, unit: .oz, at: 20)
        let drink = addDrink("Cup", capacity: 16, unit: .oz)
        link()
        #expect(drink.containerId == big.id)
    }

    @Test func withNoSizeMatchTheOldestContainerWins() throws {
        let oldest = addContainer("Cup", capacity: 8, unit: .oz, at: 10)
        addContainer("Cup", capacity: 16, unit: .oz, at: 20)
        let drink = addDrink("Cup", capacity: 12, unit: .oz)
        link()
        #expect(drink.containerId == oldest.id)
    }

    @Test func aDrinkWhoseContainerIsGoneStaysGray() throws {
        addContainer("Big Cup")
        let drink = addDrink("Old Mug")
        link()
        #expect(drink.containerId == nil)
        #expect(try pictureContainer(for: drink) == nil)
    }

    @Test func aLinkedDrinkIsLeftAlone() throws {
        addContainer("Cup", at: 10)
        let newer = addContainer("Cup", at: 20)
        let drink = addDrink("Cup", from: newer)
        link()
        #expect(drink.containerId == newer.id)
    }

    @Test func aDrinkFromADeletedContainerFallsBackToItsName() throws {
        let gone = addContainer("Cup", at: 10)
        let other = addContainer("Cup", at: 20)
        let drink = addDrink("Cup", from: gone)
        context.delete(gone)
        try context.save()
        #expect(try pictureContainer(for: drink)?.id == other.id)
    }
}
