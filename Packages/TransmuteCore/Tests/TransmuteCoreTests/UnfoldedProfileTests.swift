import Foundation
import SwiftData
import Testing
import TransmuteTestSupport

@testable import TransmuteCore

/// The fold runs at launch, but a profile can arrive unfolded after it: one a V1 device wrote
/// syncs in, or a widget reads the store without ever folding. Reading, exporting and editing
/// must be right for such a profile, so none of them waits for the fold.
@MainActor
struct UnfoldedProfileTests {
    static let american = Locale(identifier: "en_US")
    let container: ModelContainer
    var context: ModelContext { container.mainContext }

    init() throws {
        container = try TransmuteStore.makeTestContainer()
    }

    /// The launch fold has run on an empty store; then a V1 device's profile record arrives,
    /// as "metric on a US phone".
    private func profileSyncedInAfterLaunch() throws -> Profile {
        #expect(try TransmuteStore.foldUnitSystems(in: context) == false)
        let profile = Profile()
        profile.unitSystemRaw = "metric"
        context.insert(profile)
        try context.save()
        return profile
    }

    @Test func aProfileThatSyncsInAfterLaunchShowsWhatV1Showed() throws {
        let profile = try profileSyncedInAfterLaunch()

        let units = Units(profile, locale: Self.american)

        #expect(units.weight == .metric)
        #expect(units.height == .metric)
        #expect(units.distance == .metric)
    }

    @Test func anOwnChoiceBeatsTheLegacySystemUnitByUnit() throws {
        let profile = try profileSyncedInAfterLaunch()
        profile.heightUnit = .imperial

        let units = Units(profile, locale: Self.american)

        #expect(units.weight == .metric)
        #expect(units.height == .imperial)
        #expect(units.distance == .metric)
    }

    @Test func aBackupOfAnUnfoldedProfileKeepsItsUnits() throws {
        _ = try profileSyncedInAfterLaunch()

        let data = try DataTransfer.exportBackup(from: context)

        let json = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])
        let written = try #require(json["profile"] as? [String: Any])
        #expect(written["unitSystem"] == nil)
        #expect(written["weightUnit"] as? String == "metric")
        let other = try TransmuteStore.makeTestContainer()
        try DataTransfer.importBackup(data, into: other.mainContext)
        let restored = try #require(try Profile.canonical(in: other.mainContext))
        #expect(Units(restored, locale: Self.american).weight == .metric)
    }

    @Test func matchTheDeviceChosenBeforeTheNextLaunchSurvivesIt() throws {
        let profile = try profileSyncedInAfterLaunch()
        // What Settings writes when the person picks kilograms and leaves distance on "match the device".
        profile.setUnitChoices(UnitChoices(weight: .metric, height: nil, distance: nil))
        try context.save()

        try TransmuteStore.foldUnitSystems(in: context)

        #expect(profile.distanceUnit == nil)
        #expect(Units(profile, locale: Self.american).distance == .imperial)
    }

    @Test func writingTheUnitsClearsTheLegacySystemSoItCannotFillAChoiceLater() throws {
        let profile = try profileSyncedInAfterLaunch()

        profile.setUnitChoices(UnitChoices(height: .imperial))

        #expect(profile.unitSystemRaw == nil)
        #expect(profile.unitChoices == UnitChoices(height: .imperial))
    }

    @Test func foldingChangesNothingAPersonSees() throws {
        let profile = try profileSyncedInAfterLaunch()
        profile.weightUnit = .imperial
        let before = profile.unitChoices

        try TransmuteStore.foldUnitSystems(in: context)

        #expect(profile.unitChoices == before)
        #expect(profile.unitSystemRaw == nil)
    }
}
