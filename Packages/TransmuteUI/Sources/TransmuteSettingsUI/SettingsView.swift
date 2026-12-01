import SwiftData
import SwiftUI
import TransmuteCore
import TransmuteIntelligence
import TransmuteLogUI
import TransmuteUI

enum SettingsPane: String, CaseIterable, Identifiable {
    case general, workout, intelligence, health, data, about

    var id: Self { self }

    var title: LocalizedStringResource {
        switch self {
        case .general: SettingsScreenCopy.paneGeneral
        case .workout: SettingsScreenCopy.paneWorkout
        case .intelligence: SettingsScreenCopy.paneIntelligence
        case .health: SettingsScreenCopy.paneHealth
        case .data: SettingsScreenCopy.paneData
        case .about: SettingsScreenCopy.paneAbout
        }
    }

    var symbol: String {
        switch self {
        case .general: "gearshape"
        case .workout: "timer"
        case .intelligence: "sparkles"
        case .health: "heart"
        case .data: "hand.raised"
        case .about: "info.circle"
        }
    }
}

/// On the iPhone it's one form, pushed onto a navigation stack. On the Mac it's the tabs of the
/// Settings window, where there may be no profile yet: the settings that live on the profile
/// wait until onboarding is done.
public struct SettingsView: View {
    let profile: Profile?
    let service: any IntelligenceService

    public init(profile: Profile?, service: any IntelligenceService) {
        self.profile = profile
        self.service = service
    }

    public var body: some View {
        #if os(macOS)
            TabView {
                ForEach(SettingsPane.allCases) { pane in
                    Tab {
                        NavigationStack {
                            BrandForm {
                                SettingsPaneSections(pane: pane, profile: profile, service: service)
                            }
                            .formStyle(.grouped)
                        }
                    } label: {
                        Label {
                            Text(pane.title)
                        } icon: {
                            Image(systemName: pane.symbol)
                        }
                    }
                }
            }
            .frame(width: 600, height: 560)
        #else
            BrandForm {
                ForEach(SettingsPane.allCases) { pane in
                    SettingsPaneSections(pane: pane, profile: profile, service: service)
                }
            }
            .navigationTitle(Text(SettingsCopy.title))
        #endif
    }
}

struct SettingsPaneSections: View {
    let pane: SettingsPane
    let profile: Profile?
    let service: any IntelligenceService

    var body: some View {
        switch pane {
        case .general:
            if let profile {
                UnitsSection(profile: profile)
                EquipmentLinksSection(profile: profile)
            }
            AppearanceSection()
        case .workout:
            if let profile {
                WorkoutSections(profile: profile)
            } else {
                Section {
                    Text(SettingsScreenCopy.needsProfile)
                        .bedrockType(.body)
                        .foregroundStyle(Colors.textMuted)
                }
            }
            ReminderSettingsSection()
        case .intelligence:
            IntelligenceSection(service: service)
        case .health:
            HealthSections()
            CloudSection()
        case .data:
            PrivacySection()
            TransferSections(profile: profile)
            DeleteSection()
        case .about:
            AboutSection()
        }
    }
}

/// One status as a symbol and words, so color is never the only signal.
struct StatusRow: View {
    enum Tone {
        case good, off, problem, waiting

        var symbol: String {
            switch self {
            case .good: "checkmark.circle.fill"
            case .off: "minus.circle"
            case .problem: "exclamationmark.triangle.fill"
            case .waiting: "clock"
            }
        }

        /// The symbol's colour. The words beside it stay neutral, so this is a fill colour.
        var color: Color {
            switch self {
            case .good: Colors.success
            case .off, .waiting: Colors.textMuted
            case .problem: Colors.danger
            }
        }
    }

    let tone: Tone
    /// What the status is about, when the row is one of several.
    var title: LocalizedStringResource?
    let text: LocalizedStringResource

    var body: some View {
        Label {
            VStack(alignment: .leading, spacing: Space.s1) {
                if let title {
                    Text(title)
                        .bedrockType(.body)
                        .foregroundStyle(Colors.text)
                }
                Text(text)
                    .bedrockType(title == nil ? .body : .callout)
                    .foregroundStyle(title == nil ? Colors.text : Colors.textMuted)
            }
            .fixedSize(horizontal: false, vertical: true)
        } icon: {
            Image(systemName: tone.symbol)
                .foregroundStyle(tone.color)
                .accessibilityHidden(true)
        }
        .accessibilityElement(children: .combine)
    }
}

extension View {
    /// The picker style for Settings rows. A menu's value stays on one line and gets cut off at
    /// the accessibility text sizes, so there the choices move to their own screen, where the
    /// row and every choice can wrap.
    func settingsPickerStyle() -> some View {
        modifier(SettingsPickerStyle())
    }
}

private struct SettingsPickerStyle: ViewModifier {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    func body(content: Content) -> some View {
        #if os(iOS)
            if dynamicTypeSize.isAccessibilitySize {
                content.pickerStyle(.navigationLink)
            } else {
                content.pickerStyle(.menu)
            }
        #else
            content
        #endif
    }
}

#Preview("iPhone") {
    let fixture = SampleData.previewFixture()
    return NavigationStack {
        SettingsView(profile: fixture.profile, service: PreviewIntelligenceService())
    }
    .modelContainer(fixture.container)
    .bedrockRoot()
}

#Preview("No profile yet") {
    NavigationStack {
        SettingsView(profile: nil, service: PreviewIntelligenceService())
    }
    .modelContainer(SampleData.emptyPreviewContainer())
    .bedrockRoot()
}
