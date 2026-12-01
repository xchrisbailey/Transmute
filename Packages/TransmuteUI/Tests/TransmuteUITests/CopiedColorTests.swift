import AppKit
import Foundation
import SwiftUI
import Testing

@testable import TransmuteUI

/// The system reads the accent colour and the launch screen's background before SwiftUI runs,
/// so those two colour sets copy Bedrock's values. A Bedrock pin move must not leave them stale.
struct CopiedColorTests {
    static let copies: [(set: String, token: Color)] = [
        ("AccentColor", Colors.primary), ("LaunchBackground", Colors.bg),
    ]

    @Test(arguments: copies.map(\.set), [ColorScheme.light, .dark])
    func colorSetMatchesItsToken(_ set: String, _ scheme: ColorScheme) throws {
        let token = try #require(Self.copies.first { $0.set == set }?.token)
        let entries = try Self.entries(of: set)
        let entry = try #require(
            entries.first { $0.idiom == "universal" && $0.isDark == (scheme == .dark) }, "\(set) has no \(scheme)")
        #expect(entry.hex == Self.hex(of: token, in: scheme))
    }

    /// The watch is always dark: its tint is the dark primary, and its canvas is Bedrock's true
    /// black, which only resolves on watchOS.
    @Test func theWatchVariantsAreDark() throws {
        let accent = try #require(try Self.entries(of: "AccentColor").first { $0.idiom == "watch" })
        #expect(accent.hex == Self.hex(of: Colors.primary, in: .dark))
        let launch = try #require(try Self.entries(of: "LaunchBackground").first { $0.idiom == "watch" })
        #expect(launch.hex == 0x000000)
    }

    struct Entry {
        let idiom: String
        let isDark: Bool
        let hex: UInt32
    }

    static func entries(of set: String) throws -> [Entry] {
        let url = BrandAssetsTests.repo.appending(path: "Apps/Shared/Assets.xcassets/\(set).colorset/Contents.json")
        let json = try JSONSerialization.jsonObject(with: Data(contentsOf: url)) as? [String: Any]
        let colors = try #require(json?["colors"] as? [[String: Any]])
        return try colors.map { color in
            let appearances = color["appearances"] as? [[String: String]] ?? []
            let components = try #require((color["color"] as? [String: Any])?["components"] as? [String: String])
            let hex = try ["red", "green", "blue"].reduce(UInt32(0)) { hex, name in
                try (hex << 8) | channel(try #require(components[name]))
            }
            return Entry(
                idiom: color["idiom"] as? String ?? "",
                isDark: appearances.contains { $0["value"] == "dark" },
                hex: hex)
        }
    }

    /// A component written as `0xF2` or as `0.949`.
    private static func channel(_ text: String) throws -> UInt32 {
        if text.hasPrefix("0x") { return try #require(UInt32(text.dropFirst(2), radix: 16)) }
        return UInt32((try #require(Double(text)) * 255).rounded())
    }

    static func hex(of color: Color, in scheme: ColorScheme) -> UInt32 {
        var rgb: UInt32 = 0
        let appearance = NSAppearance(named: scheme == .dark ? .darkAqua : .aqua)
        appearance?.performAsCurrentDrawingAppearance {
            guard let srgb = NSColor(color).usingColorSpace(.sRGB) else { return }
            rgb = [srgb.redComponent, srgb.greenComponent, srgb.blueComponent].reduce(0) { hex, value in
                (hex << 8) | UInt32((value * 255).rounded())
            }
        }
        return rgb
    }
}
