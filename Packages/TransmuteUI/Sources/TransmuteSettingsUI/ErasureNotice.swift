import SwiftData
import SwiftUI
import TransmuteCore
import TransmuteUI

/// If iCloud couldn't be reached it says so and offers to try again, rather than claiming
/// everything is gone.
public struct ErasureNotice: View {
    @AppStorage(ErasureOutcome.defaultsKey) private var stored: String?
    @Environment(\.modelContext) private var context
    @State private var isRetrying = false

    public init() {}

    /// Forgets the report, once it's been seen or a new profile has been made.
    public static func clear(in defaults: UserDefaults = .standard) {
        defaults.removeObject(forKey: ErasureOutcome.defaultsKey)
    }

    public var body: some View {
        if let outcome = stored.flatMap(ErasureOutcome.init(rawValue:)) {
            VStack(alignment: .leading, spacing: Space.s3) {
                StatusRow(tone: outcome == .cloudFailed ? .problem : .good, text: outcome.message)
                HStack {
                    if outcome == .cloudFailed {
                        Button {
                            retry()
                        } label: {
                            Text(SettingsDataCopy.erasedRetry)
                                .bedrockType(.body)
                                .foregroundStyle(Colors.primaryText)
                        }
                        .disabled(isRetrying)
                    }
                    Button {
                        stored = nil
                    } label: {
                        Text(SettingsDataCopy.erasedDismiss)
                            .bedrockType(.body)
                            .foregroundStyle(Colors.primaryText)
                    }
                }
                .buttonStyle(.bordered)
            }
            .padding(Space.s4)
            .frame(maxWidth: .infinity, alignment: .leading)
            .cardSurface()
            .accessibilityElement(children: .contain)
        }
    }

    private func retry() {
        let container = context.container
        isRetrying = true
        Task { @MainActor in
            await DataEraser.retryCloud(for: container)
            isRetrying = false
        }
    }
}

#Preview("iCloud failed") {
    UserDefaults.standard.set(ErasureOutcome.cloudFailed.rawValue, forKey: ErasureOutcome.defaultsKey)
    return ErasureNotice()
        .padding(Space.s4)
        .bedrockRoot()
}
