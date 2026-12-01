import SwiftUI
import TransmuteIntelligence
import TransmuteUI

public struct IntelligenceNotice: View {
    let availability: IntelligenceAvailability
    @Environment(\.openURL) private var openURL

    public init(availability: IntelligenceAvailability) {
        self.availability = availability
    }

    public var body: some View {
        if !availability.canGenerate {
            VStack(alignment: .leading, spacing: Space.s3) {
                Label {
                    Text(message)
                        .bedrockType(.body)
                        .foregroundStyle(Colors.text)
                        .fixedSize(horizontal: false, vertical: true)
                } icon: {
                    if availability.resolvesOnItsOwn {
                        ProgressView()
                    } else {
                        Image(systemName: "sparkles")
                            .foregroundStyle(Colors.textMuted)
                    }
                }
                if availability == .turnedOff, let settingsURL = Self.settingsURL {
                    Button {
                        openURL(settingsURL)
                    } label: {
                        Text(Copy.openSettings)
                            .bedrockType(.body)
                            .foregroundStyle(Colors.primaryText)
                    }
                    .buttonStyle(.bordered)
                }
            }
            .padding(Space.s4)
            .frame(maxWidth: .infinity, alignment: .leading)
            .cardSurface()
            .accessibilityElement(children: .contain)
        }
    }

    private var message: LocalizedStringResource {
        switch availability {
        case .available, .turnedOff: Copy.aiUnavailable
        case .deviceNotEligible: Copy.aiDeviceNotEligible
        case .modelNotReady: Copy.aiNotReady
        }
    }

    /// Where the person can turn Apple Intelligence on: the app's page in Settings on iPhone,
    /// System Settings on Mac.
    public static var settingsURL: URL? {
        #if os(iOS)
            URL(string: UIApplication.openSettingsURLString)
        #else
            URL(string: "x-apple.systempreferences:")
        #endif
    }
}

public struct LiveIntelligenceNotice: View {
    @State private var status: IntelligenceStatus

    public init(service: any IntelligenceService) {
        _status = State(initialValue: IntelligenceStatus(service: service))
    }

    public var body: some View {
        IntelligenceNotice(availability: status.availability)
            .task { await status.watch() }
    }
}

extension IntelligenceError {
    public var message: LocalizedStringResource {
        switch self {
        case .unavailable(.deviceNotEligible): Copy.aiDeviceNotEligible
        case .unavailable(.modelNotReady): Copy.aiNotReady
        case .unavailable: Copy.aiUnavailable
        case .refused, .guardrail: Copy.aiRefused
        case .rateLimited: Copy.aiBusy
        case .unsupportedLanguage: Copy.aiLanguage
        case .tooLong, .searchLoop, .malformedOutput, .failed: Copy.aiFailed
        }
    }
}

#Preview("Turned off, light") {
    IntelligenceNotice(availability: .turnedOff)
        .padding(Space.s4)
        .background(Colors.bg)
        .bedrockRoot()
        .preferredColorScheme(.light)
}

#Preview("Downloading, dark") {
    IntelligenceNotice(availability: .modelNotReady)
        .padding(Space.s4)
        .background(Colors.bg)
        .bedrockRoot()
        .preferredColorScheme(.dark)
}
