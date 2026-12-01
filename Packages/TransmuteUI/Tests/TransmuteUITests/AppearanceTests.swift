import Foundation
import SwiftUI
import Testing
import TransmuteCore

@testable import TransmuteUI

struct AppearanceTests {
    /// What a device may have stored, and what it reads as. `mocha` and `latte` were the
    /// choices before Bedrock.
    static let stored: [(String, Appearance?)] = [
        ("system", .system), ("light", .light), ("dark", .dark), ("mocha", .dark), ("latte", .light),
        ("neon", nil), ("", nil), ("Dark", nil),
    ]

    @Test func eachChoiceForcesItsColorScheme() {
        #expect(Appearance.system.colorScheme == nil)
        #expect(Appearance.dark.colorScheme == .dark)
        #expect(Appearance.light.colorScheme == .light)
        #expect(Appearance.allCases == [.system, .light, .dark])
    }

    @Test(arguments: stored)
    func aStoredChoiceDecodes(_ raw: String, as expected: Appearance?) {
        #expect(Appearance(rawValue: raw) == expected)
    }

    /// The path the app reads: `@AppStorage` decodes through `init(rawValue:)`.
    @Test(arguments: stored)
    func aStoredChoiceReadsThroughAppStorage(_ raw: String, as expected: Appearance?) throws {
        let suite = "appearance-\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        defaults.set(raw, forKey: Appearance.defaultsKey)
        let storage = AppStorage(wrappedValue: Appearance.system, Appearance.defaultsKey, store: defaults)
        #expect(storage.wrappedValue == expected ?? .system)
    }

    @Test func theChoiceIsReadFromDefaults() throws {
        let suite = "appearance-\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        #expect(Appearance.stored(in: defaults) == .system)
        defaults.set("latte", forKey: Appearance.defaultsKey)
        #expect(Appearance.stored(in: defaults) == .light)
        defaults.set("neon", forKey: Appearance.defaultsKey)
        #expect(Appearance.stored(in: defaults) == .system)
    }

    @Test func namesAreSystemLightAndDark() {
        func english(_ key: String) -> String? {
            let entry = BrandAssetsTests.catalog[key] as? [String: Any]
            let english = (entry?["localizations"] as? [String: Any])?["en"] as? [String: Any]
            return (english?["stringUnit"] as? [String: Any])?["value"] as? String
        }
        #expect(Appearance.allCases.map { english($0.name.key) } == ["System", "Light", "Dark"])
    }

    @Test(arguments: Appearance.allCases)
    func namesAreInTheCatalog(_ appearance: Appearance) throws {
        let entry = try #require(BrandAssetsTests.catalog[appearance.name.key] as? [String: Any])
        #expect((entry["comment"] as? String)?.hasPrefix("plain.") == true)
    }

    @Test func screensShowEverythingUntilAProfileSaysOtherwise() {
        #expect(EnvironmentValues().effortDisplay == .everything)
    }
}
