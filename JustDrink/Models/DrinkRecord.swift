//
// DrinkRecord.swift
// JustDrink
//
// Created by David Barkman on 10/16/25.
// 
//

import Foundation
import SwiftData

@Model
final class DrinkRecord {
    var id: UUID = UUID()
    var timestamp: Date = Date()
    var containerName: String = ""
    var capacity: Double = 0
    var unit: VolumeUnit? = nil
    // The container the drink was logged from, so the Drink Log keeps its picture after a rename. nil for a
    // drink logged before 1.1 until DataManager.linkDrinksToContainers links it by name.
    // CloudKit field CD_containerId (String) on CD_DrinkRecord.
    var containerId: UUID? = nil

    init(timestamp: Date, containerName: String, capacity: Double, unit: VolumeUnit, containerId: UUID? = nil) {
        self.id = UUID()
        self.timestamp = timestamp
        self.containerName = containerName
        self.capacity = capacity
        self.unit = unit
        self.containerId = containerId
    }
    
    // Convert capacity to milliliters for calculations
    var capacityInML: Double {
        switch unit ?? .ml {
        case .oz:
            return capacity * 29.5735
        case .ml:
            return capacity
        case .liter:
            return capacity * 1000
        }
    }
}


