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
}
