import Foundation
import SwiftData

/// A choice of unit for each of weight, height and distance, `nil` to follow the device.
public struct UnitChoices: Equatable, Sendable {
    public var weight: UnitSystem?
    public var height: UnitSystem?
    public var distance: UnitSystem?

    public init(weight: UnitSystem? = nil, height: UnitSystem? = nil, distance: UnitSystem? = nil) {
        self.weight = weight
        self.height = height
        self.distance = distance
    }
}

extension Profile {
    /// What the profile asks for: each unit's own choice, else the legacy overall system a V1
    /// build wrote, else `nil` for the device. A V1 build resolved units the same way, so a
    /// profile shows, exports and edits exactly as it did whether or not the fold has run. Every
    /// reader of the units goes through this, which is what lets a profile that syncs in after
    /// launch, or that a widget reads, be right without the fold.
    public var unitChoices: UnitChoices {
        let legacy = unitSystemRaw.flatMap(UnitSystem.init(rawValue:))
        return UnitChoices(
            weight: weightUnit ?? legacy, height: heightUnit ?? legacy, distance: distanceUnit ?? legacy)
    }

    /// Writes the three units and clears the legacy overall system, so a `nil` written here stays
    /// a choice to follow the device and the system can't fill it in later. Every write of the
    /// units goes through this.
    public func setUnitChoices(_ choices: UnitChoices) {
        weightUnit = choices.weight
        heightUnit = choices.height
        distanceUnit = choices.distance
        unitSystemRaw = nil
    }

    /// Moves the legacy overall system into the three units and clears it. `unitChoices` already
    /// reads it, so this changes nothing a person sees. It exists so the value reaches the units
    /// that sync, which lets SchemaV3 drop `unitSystemRaw` once no V1 build is left. Running it
    /// again changes nothing.
    ///
    /// - Returns: Whether anything changed, so a caller saves only when it has to.
    @discardableResult
    public func foldUnitSystem() -> Bool {
        guard unitSystemRaw != nil else { return false }
        setUnitChoices(unitChoices)
        return true
    }
}

extension TransmuteStore {
    /// Folds the legacy overall system of every profile in the store into its units, and saves
    /// only if something changed. It saves like any other edit, so the change syncs; a stage in
    /// the migration plan couldn't do that, as CloudKit never sees what a migration writes.
    ///
    /// - Returns: Whether any profile changed.
    @discardableResult
    public static func foldUnitSystems(in context: ModelContext) throws -> Bool {
        var changed = false
        for profile in try context.fetch(FetchDescriptor<Profile>()) where profile.foldUnitSystem() {
            changed = true
        }
        if changed { try context.save() }
        return changed
    }
}
