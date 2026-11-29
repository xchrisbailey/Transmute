import Foundation
import SwiftData

extension Profile {
    /// Folds the legacy overall system into the three units: each unit with no choice of its own
    /// takes it, then `unitSystemRaw` is cleared. It leaves `Units(self)` showing exactly what a V1
    /// build showed, because that resolved a unit as its own choice, else the overall system,
    /// else the device. Running it again changes nothing.
    ///
    /// - Returns: Whether anything changed, so a caller saves only when it has to.
    @discardableResult
    public func foldUnitSystem() -> Bool {
        guard let raw = unitSystemRaw else { return false }
        if let system = UnitSystem(rawValue: raw) {
            weightUnit = weightUnit ?? system
            heightUnit = heightUnit ?? system
            distanceUnit = distanceUnit ?? system
        }
        unitSystemRaw = nil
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
