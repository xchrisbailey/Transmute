import SwiftUI

extension View {
    /// The label of a destructive text button (`Button(role: .destructive)` in content, not in a
    /// menu, dialog or swipe action): `dangerText` in place of the system red, and `textSubtle`
    /// once the button is disabled. On a `Label` it colours the icon too.
    ///
    ///     Button(role: .destructive, action: delete) {
    ///         Text(HistoryCopy.delete)
    ///             .destructiveButtonLabel()
    ///     }
    public func destructiveButtonLabel() -> some View {
        modifier(DestructiveButtonLabel())
    }
}

/// Reads `isEnabled`, which `.disabled(_:)` on the button sets for its label too, so a call site
/// doesn't repeat its disabled condition.
private struct DestructiveButtonLabel: ViewModifier {
    @Environment(\.isEnabled) private var isEnabled

    func body(content: Content) -> some View {
        content.foregroundStyle(isEnabled ? Colors.dangerText : Colors.textSubtle)
    }
}

private struct DestructiveButtonLabelPreview: View {
    var body: some View {
        BrandList {
            ForEach([true, false], id: \.self) { isEnabled in
                Button(role: .destructive) {
                } label: {
                    Label {
                        Text(verbatim: "Delete all data")
                            .bedrockType(.body)
                    } icon: {
                        Image(systemName: "trash")
                    }
                    .destructiveButtonLabel()
                }
                .disabled(!isEnabled)
            }
        }
        .bedrockRoot()
    }
}

#Preview("Light") {
    DestructiveButtonLabelPreview()
        .preferredColorScheme(.light)
}

#Preview("Dark") {
    DestructiveButtonLabelPreview()
        .preferredColorScheme(.dark)
}
