import SwiftUI
import TransmuteIntelligence
import TransmutePlanUI
import TransmuteUI

/// There's no switch for AI itself, since plans need it.
struct IntelligenceSection: View {
    @State private var status: IntelligenceStatus
    @AppStorage(IntelligenceSettings.routeKey) private var route = ModelRoute.onDeviceOnly
    @Environment(\.openURL) private var openURL

    init(service: any IntelligenceService) {
        _status = State(initialValue: IntelligenceStatus(service: service))
    }

    var body: some View {
        Section {
            if status.availability.canGenerate {
                StatusRow(tone: .good, text: SettingsStatusCopy.aiReady)
            } else {
                IntelligenceNotice(availability: status.availability)
            }
            // The notice has its own button when Apple Intelligence is turned off.
            if status.availability != .turnedOff, let settingsURL = IntelligenceNotice.settingsURL {
                Button {
                    openURL(settingsURL)
                } label: {
                    Text(SettingsStatusCopy.aiOpenSettings)
                        .bedrockType(.body)
                }
            }
        } header: {
            Text(SettingsScreenCopy.paneIntelligence)
                .bedrockType(.caption)
                .foregroundStyle(Colors.textMuted)
        } footer: {
            Text(SettingsStatusCopy.aiAlwaysOn)
                .bedrockType(.caption)
                .foregroundStyle(Colors.textMuted)
        }
        .task { await status.watch() }
        Section {
            Toggle(isOn: allowsCloud) {
                Text(SettingsStatusCopy.allowCloud)
                    .bedrockType(.body)
                    .foregroundStyle(Colors.text)
            }
        } footer: {
            Text(route == .allowPrivateCloudCompute ? SettingsStatusCopy.cloudOn : SettingsStatusCopy.cloudOff)
                .bedrockType(.caption)
                .foregroundStyle(Colors.textMuted)
                .bedrockType(.caption)
                .foregroundStyle(Colors.textMuted)
        }
    }

    private var allowsCloud: Binding<Bool> {
        Binding {
            route == .allowPrivateCloudCompute
        } set: {
            route = $0 ? .allowPrivateCloudCompute : .onDeviceOnly
        }
    }
}

#Preview {
    BrandForm {
        IntelligenceSection(service: PreviewIntelligenceService())
    }
    .bedrockRoot()
}
