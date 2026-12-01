import SwiftUI

extension View {
    /// The label of a screen's one primary action, on a `.borderedProminent` or
    /// `.glassProminent` button: `onPrimary` on the primary fill, and `textSubtle` once the
    /// button is disabled, which Bedrock keeps for disabled text.
    ///
    ///     Button(action: begin) {
    ///         Text(Copy.beginWork)
    ///             .primaryButtonLabel()
    ///     }
    ///     .buttonStyle(.borderedProminent)
    ///     .disabled(isBusy)
    public func primaryButtonLabel() -> some View {
        modifier(PrimaryButtonLabel())
    }
}

/// Reads `isEnabled`, which `.disabled(_:)` on the button sets for its label too, so a call site
/// doesn't repeat its disabled condition.
private struct PrimaryButtonLabel: ViewModifier {
    @Environment(\.isEnabled) private var isEnabled

    func body(content: Content) -> some View {
        content.foregroundStyle(isEnabled ? Colors.onPrimary : Colors.textSubtle)
    }
}

private struct PrimaryButtonLabelPreview: View {
    var body: some View {
        VStack(spacing: Space.s4) {
            ForEach([true, false], id: \.self) { isEnabled in
                Button {
                } label: {
                    Text(verbatim: "Begin the work")
                        .bedrockType(.title3)
                        .primaryButtonLabel()
                        .frame(maxWidth: .infinity, minHeight: 52)
                }
                .buttonStyle(.borderedProminent)
                .disabled(!isEnabled)
            }
        }
        .padding(Space.s4)
        .frame(maxHeight: .infinity)
        .background(Colors.bg)
        .bedrockRoot()
    }
}

#Preview("Light") {
    PrimaryButtonLabelPreview()
        .preferredColorScheme(.light)
}

#Preview("Dark") {
    PrimaryButtonLabelPreview()
        .preferredColorScheme(.dark)
}
