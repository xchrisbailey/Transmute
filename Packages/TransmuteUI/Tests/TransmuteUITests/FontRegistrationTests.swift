import Foundation
import Testing

/// Bedrock's font set asks for "Geist" and "Geist Mono" by weight, one step heavier under Bold
/// Text, and a face that isn't registered silently falls back to the system font. This Mac has
/// Geist installed, so only this test and the simulator show a missing face.
struct FontRegistrationTests {
    static let geist = ["Geist-Regular", "Geist-Medium", "Geist-SemiBold", "Geist-Bold", "Geist-ExtraBold"]
    static let geistMono = [
        "GeistMono-Regular", "GeistMono-Medium", "GeistMono-SemiBold", "GeistMono-Bold", "GeistMono-ExtraBold",
    ]

    /// `FontSet.geist` on iPhone, Mac and their widgets; `FontSet.geist.monoOnly` on the watch.
    static let expected: [(target: String, faces: [String])] = [
        ("TransmuteiOS", geist + geistMono),
        ("TransmuteWidgets", geist + geistMono),
        ("TransmuteMac", geist + geistMono),
        ("TransmuteMacWidgets", geist + geistMono),
        ("TransmuteWatch", geistMono),
        ("TransmuteWatchWidgets", geistMono),
    ]

    @Test(arguments: expected.map(\.target))
    func targetRegistersEveryFaceItsFontSetCanRequest(_ target: String) throws {
        let project = try ProjectTargets.load()
        let block = try #require(project.blocks[target], "\(target) is not in project.yml")
        let registered = Set(try ProjectTargets.registeredFonts(in: block))
        let faces = try #require(Self.expected.first { $0.target == target }?.faces)
        let missing = faces.filter { !registered.contains("\($0).otf") }
        #expect(missing.isEmpty, "\(target) doesn't register \(missing)")
    }
}

/// The targets in `project.yml`, read line by line: enough YAML for the font settings.
struct ProjectTargets {
    static let fontsFolder = "Resources/Fonts"

    let blocks: [String: [String]]

    static func load() throws -> ProjectTargets {
        let url = BrandAssetsTests.repo.appending(path: "project.yml")
        let lines = try String(contentsOf: url, encoding: .utf8).components(separatedBy: .newlines)
        var blocks: [String: [String]] = [:]
        var inTargets = false
        var current: String?
        for line in lines {
            if line == "targets:" {
                inTargets = true
            } else if let first = line.first, !first.isWhitespace, first != "#" {
                inTargets = false
                current = nil
            } else if inTargets, let match = line.wholeMatch(of: /\ \ ([A-Za-z]+):/) {
                current = String(match.1)
                blocks[current!] = []
            } else if let current {
                blocks[current]?.append(line)
            }
        }
        return ProjectTargets(blocks: blocks)
    }

    /// Font files that are both copied into the target's bundle and registered with the system:
    /// listed in `UIAppFonts` on iOS and watchOS, or found through `ATSApplicationFontsPath` on
    /// macOS, which registers every font in the bundle's Resources.
    static func registeredFonts(in block: [String]) throws -> [String] {
        let bundled = try bundledFonts(in: block)
        if block.contains(where: { $0.contains("platform: macOS") }) {
            return block.contains(where: { $0.contains("ATSApplicationFontsPath: .") }) ? bundled : []
        }
        let listed = block.compactMap { $0.firstMatch(of: /UIAppFonts: \[(.*)\]/)?.1 }
            .flatMap { $0.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) } }
        return listed.filter(bundled.contains)
    }

    private static func bundledFonts(in block: [String]) throws -> [String] {
        let folder = BrandAssetsTests.repo.appending(path: fontsFolder)
        var fonts: [String] = []
        for line in block {
            guard let match = line.firstMatch(of: /- (?:path: )?Resources\/Fonts(?:\/([^\s\/]+))?\s*$/) else {
                continue
            }
            if let file = match.1 {
                fonts.append(String(file))
            } else {
                fonts += try FileManager.default.contentsOfDirectory(atPath: folder.path)
            }
        }
        return fonts.filter {
            $0.hasSuffix(".otf") && FileManager.default.fileExists(atPath: folder.appending(path: $0).path)
        }
    }
}
