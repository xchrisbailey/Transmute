import Foundation
import SwiftData

/// The schema after `barbellKg` left the profile and the units became three choices. It holds
/// copies of the models that changed, `Profile` and the `BodyweightEntry` related to it; the
/// others are the SchemaV1 classes, which the migration leaves as they are. SchemaV1 itself stays
/// as it shipped so its store hash still matches.
///
/// The CloudKit rules in the SchemaV1 header apply. The record fields `barbellKg` and
/// `unitSystemRaw` stay in CloudKit Production, so V1 builds still on a device keep working.
public enum SchemaV2: VersionedSchema {
    public static let versionIdentifier = Schema.Version(2, 0, 0)

    public static var models: [any PersistentModel.Type] {
        [
            Profile.self, BodyweightEntry.self, SchemaV1.CustomExercise.self,
            SchemaV1.Plan.self, SchemaV1.PlanDay.self, SchemaV1.PlannedExercise.self, SchemaV1.PlannedSet.self,
            SchemaV1.Workout.self, SchemaV1.LoggedExercise.self, SchemaV1.LoggedSet.self,
            SchemaV1.PersonalRecord.self,
        ]
    }
}
