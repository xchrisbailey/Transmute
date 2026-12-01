import SwiftData
import SwiftUI
import TransmuteCore
import TransmutePlanUI
import TransmuteUI

/// Changes save straight away and reach the session on its next set.
struct WorkoutSections: View {
    @Bindable var profile: Profile
    @Environment(\.modelContext) private var context

    var body: some View {
        Group {
            Section {
                restPicker(SettingsScreenCopy.workingRest, seconds: $profile.preferences.workingRestSeconds)
                restPicker(SettingsScreenCopy.warmUpRest, seconds: $profile.preferences.warmUpRestSeconds)
            } header: {
                Text(SettingsScreenCopy.rest)
                    .bedrockType(.caption)
                    .foregroundStyle(Colors.textMuted)
            } footer: {
                Text(SettingsScreenCopy.restNote)
                    .bedrockType(.caption)
                    .foregroundStyle(Colors.textMuted)
            }
            Section {
                Toggle(isOn: $profile.preferences.autoStartRest) {
                    Text(SettingsScreenCopy.autoStartRest)
                        .bedrockType(.body)
                        .foregroundStyle(Colors.text)
                }
                Toggle(isOn: $profile.preferences.restSound) {
                    Text(SettingsScreenCopy.restSound)
                        .bedrockType(.body)
                        .foregroundStyle(Colors.text)
                }
                Toggle(isOn: $profile.preferences.restHaptics) {
                    Text(SettingsScreenCopy.restHaptics)
                        .bedrockType(.body)
                        .foregroundStyle(Colors.text)
                }
            } header: {
                Text(SettingsScreenCopy.restAlerts)
                    .bedrockType(.caption)
                    .foregroundStyle(Colors.textMuted)
            } footer: {
                Text(SettingsScreenCopy.restHapticsNote)
                    .bedrockType(.caption)
                    .foregroundStyle(Colors.textMuted)
            }
            Section {
                effortPicker(
                    SettingsScreenCopy.showRPE, stored: $profile.preferences.showRPE,
                    automaticShows: WorkoutPreferences().showsRPE(for: profile.experience))
                effortPicker(
                    SettingsScreenCopy.showPercentOfMax, stored: $profile.preferences.showPercentOfMax,
                    automaticShows: WorkoutPreferences().showsPercentOfMax(for: profile.experience))
            } header: {
                Text(SettingsScreenCopy.setsShow)
                    .bedrockType(.caption)
                    .foregroundStyle(Colors.textMuted)
            } footer: {
                // The same one-line explanations as the plan's "What's this?" glossary.
                VStack(alignment: .leading, spacing: Space.s2) {
                    Text(PlanCopy.rpeHelp)
                    Text(PlanCopy.oneRepMaxHelp)
                    Text(SettingsScreenCopy.effortNote)
                }
                .bedrockType(.caption)
                .foregroundStyle(Colors.textMuted)
            }
            Section {
                Toggle(isOn: $profile.preferences.warmUpSets) {
                    Text(SettingsScreenCopy.warmUpSets)
                        .bedrockType(.body)
                        .foregroundStyle(Colors.text)
                }
            } footer: {
                Text(SettingsScreenCopy.warmUpSetsNote)
                    .bedrockType(.caption)
                    .foregroundStyle(Colors.textMuted)
            }
        }
        .onChange(of: profile.preferences) {
            try? context.save()
        }
    }

    private func restPicker(_ label: LocalizedStringResource, seconds: Binding<Double>) -> some View {
        Picker(selection: seconds) {
            ForEach(RestChoices.including(seconds.wrappedValue), id: \.self) { choice in
                Text(verbatim: RestChoices.label(choice)).tag(choice)
            }
        } label: {
            Text(label)
                .bedrockType(.body)
                .foregroundStyle(Colors.text)
        }
        .settingsPickerStyle()
    }

    private func effortPicker(
        _ label: LocalizedStringResource, stored: Binding<Bool?>, automaticShows: Bool
    ) -> some View {
        let choice = Binding {
            EffortChoice(stored.wrappedValue)
        } set: {
            stored.wrappedValue = $0.stored
        }
        return Picker(selection: choice) {
            ForEach(EffortChoice.allCases, id: \.self) { choice in
                Text(choice.label(automaticShows: automaticShows)).tag(choice)
            }
        } label: {
            Text(label)
                .bedrockType(.body)
                .foregroundStyle(Colors.text)
        }
        .settingsPickerStyle()
    }
}

#Preview {
    let fixture = SampleData.previewFixture()
    return BrandForm {
        WorkoutSections(profile: fixture.profile)
    }
    .modelContainer(fixture.container)
    .bedrockRoot()
}
