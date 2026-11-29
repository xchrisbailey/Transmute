import Foundation
import SwiftData
import Testing
import TransmuteTestSupport

@testable import TransmuteCore

/// A V1 build resolved a unit as its own choice, else the overall system, else the device's.
/// The fold has to leave every profile showing exactly that.
func unitsAV1BuildShowed(
    system: UnitSystem?, weight: UnitSystem?, height: UnitSystem?, distance: UnitSystem?, locale: Locale
) -> [UnitSystem] {
    let overall = system ?? .preferred(for: locale)
    return [weight ?? overall, height ?? overall, distance ?? overall]
}

@MainActor
struct UnitFoldTests {
    let container: ModelContainer
    var context: ModelContext { container.mainContext }

    init() throws {
        container = try TransmuteStore.makeTestContainer()
    }

    @Test func eachUnitWithoutAChoiceTakesTheOverallSystem() {
        let profile = Profile()
        profile.unitSystemRaw = "imperial"
        profile.heightUnit = .metric

        #expect(profile.foldUnitSystem())

        #expect(profile.weightUnit == .imperial)
        #expect(profile.heightUnit == .metric)
        #expect(profile.distanceUnit == .imperial)
        #expect(profile.unitSystemRaw == nil)
    }

    @Test func aSystemThatMatchesTheDeviceIsStillWrittenSoALaterRegionChangeCannotMoveIt() {
        let profile = Profile()
        profile.unitSystemRaw = "metric"
        profile.foldUnitSystem()
        #expect(Units(profile, locale: Locale(identifier: "en_US")).weight == .metric)
    }

    @Test func aProfileWithoutAnOverallSystemIsLeftAlone() {
        let profile = Profile()
        profile.distanceUnit = .metric
        #expect(!profile.foldUnitSystem())
        #expect(profile.weightUnit == nil && profile.heightUnit == nil)
        #expect(profile.distanceUnit == .metric)
    }

    @Test func aSystemNoBuildKnowsIsClearedAndLeavesTheUnitsFollowingTheDevice() {
        let profile = Profile()
        profile.unitSystemRaw = "furlongs"
        #expect(profile.foldUnitSystem())
        #expect(profile.unitSystemRaw == nil)
        #expect(profile.weightUnit == nil && profile.heightUnit == nil && profile.distanceUnit == nil)
    }

    @Test func foldingTwiceChangesNothingTheSecondTime() {
        let profile = Profile()
        profile.unitSystemRaw = "imperial"
        profile.foldUnitSystem()
        let once = [profile.weightUnitRaw, profile.heightUnitRaw, profile.distanceUnitRaw, profile.unitSystemRaw]

        #expect(!profile.foldUnitSystem())

        #expect([profile.weightUnitRaw, profile.heightUnitRaw, profile.distanceUnitRaw, profile.unitSystemRaw] == once)
    }

    @Test func theStoreFoldSavesWhenAProfileChangedAndSyncsEveryProfile() throws {
        for system in ["imperial", "metric"] {
            let profile = Profile()
            profile.unitSystemRaw = system
            context.insert(profile)
        }
        try context.save()

        #expect(try TransmuteStore.foldUnitSystems(in: context))

        #expect(!context.hasChanges)
        let fresh = ModelContext(container)
        let profiles = try fresh.fetch(FetchDescriptor<Profile>())
        #expect(profiles.count == 2)
        #expect(profiles.allSatisfy { $0.unitSystemRaw == nil && $0.weightUnit != nil })
        #expect(try TransmuteStore.foldUnitSystems(in: fresh) == false)
    }

    @Test func theStoreFoldDoesNotSaveWhenNothingChanged() throws {
        let profile = Profile()
        profile.weightUnit = .metric
        context.insert(profile)
        try context.save()
        // An unrelated edit still waiting to be saved: a fold that saved would have written it.
        profile.heightCm = 180

        #expect(try TransmuteStore.foldUnitSystems(in: context) == false)

        #expect(context.hasChanges)
    }

    @Test func aStoreWithNoProfileFoldsNothing() throws {
        #expect(try TransmuteStore.foldUnitSystems(in: context) == false)
    }

    // MARK: - Backup restore

    private func v1File(system: String?, weight: String?, height: String?, distance: String?) throws -> Data {
        let url = try #require(Bundle.module.url(forResource: "Fixtures/backup-d9dbad2", withExtension: "json"))
        var backup = try #require(JSONSerialization.jsonObject(with: Data(contentsOf: url)) as? [String: Any])
        var profile = try #require(backup["profile"] as? [String: Any])
        for (key, value) in [
            "unitSystem": system, "weightUnit": weight, "heightUnit": height, "distanceUnit": distance,
        ] {
            profile[key] = value
        }
        backup["profile"] = profile
        return try JSONSerialization.data(withJSONObject: backup)
    }

    struct V1File: Sendable {
        var system: String?
        var weight: String?
        var height: String?
        var distance: String?
    }

    nonisolated static let restoreCases: [V1File] = [
        V1File(), V1File(system: "metric"), V1File(system: "imperial"),
        V1File(weight: "imperial", height: "metric", distance: "imperial"),
        V1File(system: "metric", weight: "imperial"),
        V1File(system: "imperial", height: "metric", distance: "metric"),
        V1File(system: "imperial", weight: "metric", height: "metric", distance: "metric"),
    ]

    @Test(arguments: restoreCases, [Locale(identifier: "en_US"), Locale(identifier: "de_DE")])
    func restoringAV1FileGivesTheUnitsItShowed(file: V1File, locale: Locale) throws {
        let data = try v1File(system: file.system, weight: file.weight, height: file.height, distance: file.distance)

        try DataTransfer.importBackup(data, into: context)

        let profile = try #require(try Profile.canonical(in: context))
        let units = Units(profile, locale: locale)
        #expect(
            [units.weight, units.height, units.distance]
                == unitsAV1BuildShowed(
                    system: file.system.flatMap(UnitSystem.init(rawValue:)),
                    weight: file.weight.flatMap(UnitSystem.init(rawValue:)),
                    height: file.height.flatMap(UnitSystem.init(rawValue:)),
                    distance: file.distance.flatMap(UnitSystem.init(rawValue:)), locale: locale))
        #expect(profile.unitSystemRaw == nil)
    }

    @Test func aV2ExportCarriesNeitherLegacyKey() throws {
        let profile = Profile()
        profile.weightUnit = .metric
        context.insert(profile)

        let data = try DataTransfer.exportBackup(from: context)

        let json = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])
        let written = try #require(json["profile"] as? [String: Any])
        #expect(written["barbellKg"] == nil)
        #expect(written["unitSystem"] == nil)
        #expect(written["weightUnit"] as? String == "metric")
        #expect(json["formatVersion"] as? Int == 1)
    }
}
