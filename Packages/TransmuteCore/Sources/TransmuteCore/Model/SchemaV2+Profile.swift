import Foundation
import SwiftData

extension SchemaV2 {

    @Model public final class Profile {
        public var id = UUID()
        public var createdAt = Date.now
        public var heightCm: Double?
        public var birthYear: Int?
        public var sexRaw: String?
        public var experienceRaw = ExperienceLevel.beginner.rawValue
        /// Optional; empty when the goal isn't about a sport.
        public var sports: [String] = []
        public var goalText = ""
        public var goalTagsRaw: [String] = []
        public var schedule = Schedule()
        public var equipmentRaw: [String] = []
        /// Injuries and limitations in plain words; plans treat them as constraints.
        public var limitations = ""
        /// Body areas the limitations name, picked as chips.
        public var limitationAreasRaw: [String] = []
        /// Load increments and held exercises for the progression engine.
        public var progression: ProgressionSettings = ProgressionSettings()
        /// Lifts an experienced person entered, for starting loads.
        public var knownLifts: [KnownLift] = []
        /// Bars, plates, dumbbells and machine steps, for the plate calculator and for rounding
        /// loads. Starts as the commercial-gym preset in the locale's unit.
        public var plates = PlateInventory.standard()
        /// Legacy: the overall system a V1 build wrote, which every unit without its own choice
        /// followed. Nothing writes it any more. `unitChoices` reads it, so a profile that hasn't
        /// been folded still shows what V1 showed; `foldUnitSystem()` copies it into the units below
        /// and clears it, so it syncs there. SchemaV3 drops it once no V1 build is left on any device.
        public var unitSystemRaw: String?
        /// The unit for weights, heights and distances; `nil` follows the device. Read them through
        /// `Units(profile)`.
        public var weightUnitRaw: String?
        public var heightUnitRaw: String?
        public var distanceUnitRaw: String?
        /// Rest times, rest alerts, RPE and %1RM, and warm-up sets.
        public var preferences: WorkoutPreferences = WorkoutPreferences()

        @Relationship(deleteRule: .cascade, inverse: \BodyweightEntry.profile)
        public var bodyweights: [BodyweightEntry]? = []

        public init() {}

        public var sex: Sex? {
            get { sexRaw.flatMap(Sex.init(rawValue:)) }
            set { sexRaw = newValue?.rawValue }
        }

        public var experience: ExperienceLevel {
            get { ExperienceLevel(rawValue: experienceRaw) ?? .beginner }
            set { experienceRaw = newValue.rawValue }
        }

        public var goalTags: [GoalTag] {
            get { goalTagsRaw.compactMap(GoalTag.init(rawValue:)) }
            set { goalTagsRaw = newValue.map(\.rawValue) }
        }

        public var equipment: [Equipment] {
            get { equipmentRaw.compactMap(Equipment.init(rawValue:)) }
            set { equipmentRaw = newValue.map(\.rawValue) }
        }

        public var limitationAreas: [BodyArea] {
            get { limitationAreasRaw.compactMap(BodyArea.init(rawValue:)) }
            set { limitationAreasRaw = newValue.map(\.rawValue) }
        }

        public var weightUnit: UnitSystem? {
            get { weightUnitRaw.flatMap(UnitSystem.init(rawValue:)) }
            set { weightUnitRaw = newValue?.rawValue }
        }

        public var heightUnit: UnitSystem? {
            get { heightUnitRaw.flatMap(UnitSystem.init(rawValue:)) }
            set { heightUnitRaw = newValue?.rawValue }
        }

        public var distanceUnit: UnitSystem? {
            get { distanceUnitRaw.flatMap(UnitSystem.init(rawValue:)) }
            set { distanceUnitRaw = newValue?.rawValue }
        }

        /// The most recent bodyweight, from Health or entered by hand.
        public var latestBodyweightKg: Double? {
            bodyweights?.max { $0.date < $1.date }?.kg
        }
    }

    @Model public final class BodyweightEntry {
        public var date = Date.now
        public var kg = 0.0
        /// Set when the value came from Health, so it isn't imported twice.
        public var healthKitSampleID: UUID?
        public var profile: Profile?

        public init(date: Date = .now, kg: Double, healthKitSampleID: UUID? = nil) {
            self.date = date
            self.kg = kg
            self.healthKitSampleID = healthKitSampleID
        }
    }
}
