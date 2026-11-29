import Foundation
import SwiftData
import Testing

@testable import TransmuteCore

/// A store a V1 build wrote, opened by this build. Each test writes it with a SchemaV1-only
/// container in a temporary directory, closes it, and reopens it with the current schema and
/// the migration plan, the way an update opens a store already on a device.
struct SchemaMigrationTests {
    struct V1Profile: Sendable, CustomTestStringConvertible {
        var system: UnitSystem?
        var weight: UnitSystem?
        var height: UnitSystem?
        var distance: UnitSystem?
        var barKg = 20.0

        var testDescription: String {
            "system \(system?.rawValue ?? "nil"), weight \(weight?.rawValue ?? "nil"), "
                + "height \(height?.rawValue ?? "nil"), distance \(distance?.rawValue ?? "nil"), bar \(barKg)"
        }
    }

    static let unitCases: [V1Profile] = {
        let systems: [UnitSystem?] = [nil, .metric, .imperial]
        let overrides = [
            V1Profile(),
            V1Profile(weight: .imperial, height: .metric, distance: .imperial),
            V1Profile(weight: .metric, height: .imperial, distance: .metric),
            V1Profile(height: .metric),
            V1Profile(weight: .imperial, distance: .metric),
        ]
        return systems.flatMap { system in
            overrides.map { choice in
                var profile = choice
                profile.system = system
                return profile
            }
        }
    }()

    static let locales = [Locale(identifier: "en_US"), Locale(identifier: "en_GB")]

    private static func makeDirectory() throws -> URL {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("TransmuteMigration-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        return directory
    }

    private static func configuration(_ directory: URL) -> ModelConfiguration {
        ModelConfiguration(url: directory.appendingPathComponent("Transmute.sqlite"), cloudKitDatabase: .none)
    }

    /// Writes a V1 store holding `profile`, a bodyweight and a plan, and returns what the V1
    /// profile reported for its bar. The container is gone when this returns.
    private static func writeV1Store(_ profile: V1Profile, in directory: URL) throws -> Double {
        let container = try ModelContainer(
            for: Schema(versionedSchema: SchemaV1.self), configurations: configuration(directory))
        let context = ModelContext(container)
        let stored = SchemaV1.Profile()
        stored.heightCm = 181
        stored.unitSystem = profile.system
        stored.weightUnit = profile.weight
        stored.heightUnit = profile.height
        stored.distanceUnit = profile.distance
        var kit = stored.plates
        kit.setBarKg(profile.barKg)
        stored.plates = kit
        stored.barbellKg = kit.barKg
        stored.bodyweights = [SchemaV1.BodyweightEntry(kg: 80)]
        context.insert(stored)
        context.insert(SchemaV1.Plan(name: "Kept", startDate: .now))
        try context.save()
        return stored.plates.barKg
    }

    private static func reopen(_ directory: URL) throws -> ModelContainer {
        try ModelContainer(
            for: TransmuteStore.schema, migrationPlan: TransmuteMigrationPlan.self,
            configurations: configuration(directory))
    }

    @Test(arguments: unitCases, locales)
    func aMigratedProfileShowsTheUnitsItShowedBeforeOnceTheFoldHasRun(profile: V1Profile, locale: Locale) throws {
        let directory = try Self.makeDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        _ = try Self.writeV1Store(profile, in: directory)

        let container = try Self.reopen(directory)
        let context = ModelContext(container)
        try TransmuteStore.foldUnitSystems(in: context)

        let migrated = try #require(try Profile.canonical(in: context))
        let units = Units(migrated, locale: locale)
        #expect(
            [units.weight, units.height, units.distance]
                == unitsAV1BuildShowed(
                    system: profile.system, weight: profile.weight, height: profile.height,
                    distance: profile.distance, locale: locale))
        #expect(migrated.unitSystemRaw == nil)
    }

    @Test(arguments: [20.4117, 15.0, 20.0, 25.0])
    func theBarSurvivesTheMigration(barKg: Double) throws {
        let directory = try Self.makeDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let before = try Self.writeV1Store(V1Profile(barKg: barKg), in: directory)

        let context = ModelContext(try Self.reopen(directory))

        let migrated = try #require(try Profile.canonical(in: context))
        #expect(migrated.plates.barKg == before)
        #expect(migrated.plates.barKg == barKg)
    }

    @Test func everythingElseInTheStoreComesThroughTheMigration() throws {
        let directory = try Self.makeDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        _ = try Self.writeV1Store(V1Profile(), in: directory)

        let context = ModelContext(try Self.reopen(directory))

        let migrated = try #require(try Profile.canonical(in: context))
        #expect(migrated.heightCm == 181)
        #expect(migrated.bodyweights?.map(\.kg) == [80])
        #expect(try context.fetch(FetchDescriptor<Plan>()).map(\.name) == ["Kept"])
    }

    @Test func theFoldIsSavedSoAFurtherLaunchFindsNothingToDo() throws {
        let directory = try Self.makeDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        _ = try Self.writeV1Store(V1Profile(system: .imperial), in: directory)

        do {
            let context = ModelContext(try Self.reopen(directory))
            #expect(try TransmuteStore.foldUnitSystems(in: context))
        }

        let context = ModelContext(try Self.reopen(directory))
        #expect(try TransmuteStore.foldUnitSystems(in: context) == false)
        let profile = try #require(try Profile.canonical(in: context))
        #expect(profile.weightUnit == .imperial && profile.unitSystemRaw == nil)
    }

    /// A widget opens the store with the migration plan and never folds. A profile a V1 build
    /// made as "metric on a US phone" must still read in kilograms there.
    @Test func aWidgetReadingAMigratedStoreWithoutTheFoldFormatsInTheProfilesUnits() throws {
        let directory = try Self.makeDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        _ = try Self.writeV1Store(V1Profile(system: .metric), in: directory)
        let calendar = Calendar(identifier: .iso8601)
        let monday = calendar.dateInterval(of: .weekOfYear, for: Date(timeIntervalSince1970: 1_790_000_000))!.start
        do {
            let context = ModelContext(try Self.reopen(directory))
            let plan = try #require(try context.fetch(FetchDescriptor<Plan>()).first)
            plan.startDate = monday
            plan.weekCount = 1
            let day = PlanDay(week: 1, weekday: 1, focus: "Upper")
            let exercise = PlannedExercise(exerciseID: "bench-press", order: 0)
            for index in 0..<3 {
                let set = PlannedSet(order: index)
                set.targetReps = 5
                set.targetLoadKg = 80
                exercise.sets?.append(set)
            }
            day.exercises?.append(exercise)
            plan.days?.append(day)
            try context.save()
        }

        let context = ModelContext(try Self.reopen(directory))
        let glance = try TodayGlance.load(
            from: context, on: monday.addingTimeInterval(12 * 3_600), calendar: calendar,
            locale: Locale(identifier: "en_US"))

        #expect(glance.nextLift?.text == "Bench press 3×5 · 80 kg")
        #expect(try Profile.canonical(in: context)?.unitSystemRaw == "metric")
    }
}
