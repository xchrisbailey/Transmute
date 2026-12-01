import SwiftData
import SwiftUI
import TransmuteCore
import TransmuteUI

struct UnitsSection: View {
    @Bindable var profile: Profile
    @Environment(\.modelContext) private var context

    var body: some View {
        Section {
            Picker(selection: unit(\.weight)) {
                Text(SettingsScreenCopy.kilograms).tag(UnitSystem.metric)
                Text(SettingsScreenCopy.pounds).tag(UnitSystem.imperial)
            } label: {
                Text(SettingsScreenCopy.weight)
                    .bedrockType(.body)
                    .foregroundStyle(Colors.text)
            }
            .settingsPickerStyle()
            Picker(selection: unit(\.height)) {
                Text(SettingsScreenCopy.matchDevice).tag(UnitSystem?.none)
                Text(SettingsScreenCopy.centimetres).tag(UnitSystem?.some(.metric))
                Text(SettingsScreenCopy.feetAndInches).tag(UnitSystem?.some(.imperial))
            } label: {
                Text(SettingsScreenCopy.height)
                    .bedrockType(.body)
                    .foregroundStyle(Colors.text)
            }
            .settingsPickerStyle()
            Picker(selection: unit(\.distance)) {
                Text(SettingsScreenCopy.matchDevice).tag(UnitSystem?.none)
                Text(SettingsScreenCopy.kilometres).tag(UnitSystem?.some(.metric))
                Text(SettingsScreenCopy.miles).tag(UnitSystem?.some(.imperial))
            } label: {
                Text(SettingsScreenCopy.distance)
                    .bedrockType(.body)
                    .foregroundStyle(Colors.text)
            }
            .settingsPickerStyle()
        } header: {
            Text(SettingsScreenCopy.units)
                .bedrockType(.caption)
                .foregroundStyle(Colors.textMuted)
        } footer: {
            Text(SettingsScreenCopy.unitsNote)
                .bedrockType(.caption)
                .foregroundStyle(Colors.textMuted)
        }
    }

    private func unit<Value>(_ keyPath: WritableKeyPath<UnitSettings, Value>) -> Binding<Value> {
        Binding {
            UnitSettings(profile)[keyPath: keyPath]
        } set: { value in
            var settings = UnitSettings(profile)
            settings[keyPath: keyPath] = value
            settings.apply(to: profile)
            try? context.save()
        }
    }
}

/// Rows to the bar and plates setup and the progression settings, which are the
/// same screens the Profile links to. Here they save straight away.
struct EquipmentLinksSection: View {
    @Bindable var profile: Profile
    @Environment(\.modelContext) private var context

    var body: some View {
        Section {
            NavigationLink {
                PlateSetupView(inventory: plates)
            } label: {
                Text(PlateCopy.setup)
                    .bedrockType(.body)
                    .foregroundStyle(Colors.text)
            }
            NavigationLink {
                ProgressionSettingsView(profile: profile)
            } label: {
                Text(ProgressionCopy.title)
                    .bedrockType(.body)
                    .foregroundStyle(Colors.text)
            }
        } header: {
            Text(SettingsScreenCopy.equipment)
                .bedrockType(.caption)
                .foregroundStyle(Colors.textMuted)
        } footer: {
            Text(SettingsScreenCopy.equipmentNote)
                .bedrockType(.caption)
                .foregroundStyle(Colors.textMuted)
        }
    }

    private var plates: Binding<PlateInventory> {
        Binding {
            profile.plates
        } set: { plates in
            profile.plates = plates
            try? context.save()
        }
    }
}

struct AppearanceSection: View {
    @AppStorage(Appearance.defaultsKey) private var appearance = Appearance.system

    var body: some View {
        Section {
            Picker(selection: $appearance) {
                ForEach(Appearance.allCases) { appearance in
                    Text(appearance.name).tag(appearance)
                }
            } label: {
                Text(SettingsScreenCopy.appearance)
                    .bedrockType(.body)
                    .foregroundStyle(Colors.text)
            }
            .settingsPickerStyle()
        } header: {
            Text(SettingsScreenCopy.appearance)
                .bedrockType(.caption)
                .foregroundStyle(Colors.textMuted)
        } footer: {
            Text(SettingsScreenCopy.appearanceNote)
                .bedrockType(.caption)
                .foregroundStyle(Colors.textMuted)
        }
    }
}

#Preview {
    let fixture = SampleData.previewFixture()
    return NavigationStack {
        BrandForm {
            UnitsSection(profile: fixture.profile)
            EquipmentLinksSection(profile: fixture.profile)
            AppearanceSection()
        }
    }
    .modelContainer(fixture.container)
    .bedrockRoot()
}
