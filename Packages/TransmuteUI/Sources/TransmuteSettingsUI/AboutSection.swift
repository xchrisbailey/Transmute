import SwiftUI
import TransmuteUI

struct AboutInfo: Equatable {
    /// What stands in for a version or build number the bundle doesn't have.
    static let missing = "–"

    let version: String
    let build: String

    init(infoDictionary: [String: Any]?) {
        version = Self.value("CFBundleShortVersionString", in: infoDictionary)
        build = Self.value("CFBundleVersion", in: infoDictionary)
    }

    static var current: AboutInfo { AboutInfo(infoDictionary: Bundle.main.infoDictionary) }

    private static func value(_ key: String, in infoDictionary: [String: Any]?) -> String {
        guard let text = infoDictionary?[key] as? String else { return missing }
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? missing : trimmed
    }
}

struct AboutSection: View {
    private let info = AboutInfo.current
    @State private var showsLicence = false
    @Environment(\.bedrockFontSet) private var fontSet
    @Environment(\.legibilityWeight) private var legibilityWeight

    var body: some View {
        Section {
            VStack(alignment: .leading, spacing: Space.s1) {
                Text(versionLine)
                    .bedrockType(.body)
                    .foregroundStyle(Colors.text)
                buildRow
            }
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityElement(children: .combine)
            Text(SettingsAboutCopy.catalog)
                .bedrockType(.body)
                .foregroundStyle(Colors.text)
                .fixedSize(horizontal: false, vertical: true)
            Button {
                showsLicence = true
            } label: {
                Label {
                    Text(SettingsAboutCopy.licence)
                        .bedrockType(.body)
                        .fixedSize(horizontal: false, vertical: true)
                } icon: {
                    Image(systemName: "doc.text")
                        .accessibilityHidden(true)
                }
            }
            // A sheet rather than a pushed screen: on the Mac a push swaps the Settings tabs for a
            // back button and leaves the wrong tab lit. On the button, not the section, whose
            // modifiers are applied to every row.
            .sheet(isPresented: $showsLicence) {
                FontLicenceSheet()
            }
        } header: {
            Text(SettingsScreenCopy.paneAbout)
                .bedrockType(.caption)
                .foregroundStyle(Colors.textMuted)
        }
    }

    /// The `voice.about` line, with the version itself in body's figures. A run of an
    /// `AttributedString` can't take a view modifier, so the font is built from the environment.
    private var versionLine: AttributedString {
        var line = AttributedString(String(localized: Copy.about(version: info.version)))
        if let range = line.range(of: info.version) {
            line[range].font = Font.bedrock(.body.numeric, fontSet: fontSet, bold: legibilityWeight == .bold)
        }
        return line
    }

    /// "Build" and its number side by side, or one under the other when they don't fit.
    private var buildRow: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: Space.s2) {
                buildLabel
                buildNumber
            }
            VStack(alignment: .leading, spacing: Space.s1) {
                buildLabel
                buildNumber
            }
        }
    }

    private var buildLabel: some View {
        Text(SettingsAboutCopy.build)
            .bedrockType(.caption)
            .foregroundStyle(Colors.textMuted)
    }

    private var buildNumber: some View {
        Text(info.build)
            .bedrockType(.callout.numeric)
            .foregroundStyle(Colors.text)
    }
}

struct FontLicenceSheet: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            FontLicenceView()
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button {
                            dismiss()
                        } label: {
                            Text(SettingsAboutCopy.done)
                        }
                    }
                }
        }
        #if os(macOS)
            .frame(minWidth: 560, minHeight: 480)
        #endif
    }
}

/// The SIL Open Font License for Geist and Geist Mono, shown as it's written in the bundled
/// `OFL.txt`.
struct FontLicenceView: View {
    private let text = Self.bundledText()

    var body: some View {
        ScrollView {
            Group {
                if let text {
                    Text(verbatim: text)
                } else {
                    Text(SettingsAboutCopy.licenceMissing)
                }
            }
            .bedrockType(.callout)
            .foregroundStyle(Colors.text)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(Space.s4)
        }
        .background(Colors.bg)
        .navigationTitle(Text(SettingsAboutCopy.licence))
        #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
        #endif
    }

    private static func bundledText() -> String? {
        guard let url = Bundle.main.url(forResource: "OFL", withExtension: "txt") else { return nil }
        return try? String(contentsOf: url, encoding: .utf8)
    }
}
