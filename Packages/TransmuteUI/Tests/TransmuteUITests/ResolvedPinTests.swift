import Foundation
import Testing

/// Xcode Cloud only resolves packages from `ci_scripts/Package.resolved`, which the post-clone
/// script copies into the generated project. If it names a different Bedrock commit from
/// TransmuteUI's manifest, the TestFlight build fails at package resolution, which no local
/// build shows.
struct ResolvedPinTests {
    static let repo = BrandAssetsTests.repo

    @Test func xcodeCloudPinsTheBedrockCommitTheManifestNames() throws {
        let manifest = try String(
            contentsOf: Self.repo.appending(path: "Packages/TransmuteUI/Package.swift"), encoding: .utf8)
        let manifestRevision = try #require(
            manifest.firstMatch(of: /xchrisbailey\/bedrock",\s*revision:\s*"([0-9a-f]{40})"/)?.1,
            "Package.swift no longer pins Bedrock to a revision")

        let data = try Data(contentsOf: Self.repo.appending(path: "ci_scripts/Package.resolved"))
        let resolved = try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])
        let pins = try #require(resolved["pins"] as? [[String: Any]])
        let bedrock = try #require(pins.first { $0["identity"] as? String == "bedrock" }, "no bedrock pin")
        let state = try #require(bedrock["state"] as? [String: Any])

        #expect(bedrock["location"] as? String == "https://github.com/xchrisbailey/bedrock")
        #expect(state["revision"] as? String == String(manifestRevision))
    }
}
