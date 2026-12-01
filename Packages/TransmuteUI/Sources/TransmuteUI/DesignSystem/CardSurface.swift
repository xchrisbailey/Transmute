import SwiftUI

extension View {
    /// A card: the surface colour with a hairline border and Bedrock's card radius, and no
    /// shadow, since shadows are for floating layers only. Pad the content before applying it,
    /// usually by `Space.s4`.
    ///
    ///     content
    ///         .padding(Space.s4)
    ///         .cardSurface()
    public func cardSurface() -> some View {
        background(Colors.bgSurface, in: .rect(cornerRadius: Radius.md))
            .overlay {
                RoundedRectangle(cornerRadius: Radius.md)
                    .strokeBorder(Colors.border, lineWidth: 1)
            }
    }
}

private struct CardSurfacePreview: View {
    var body: some View {
        VStack(alignment: .leading, spacing: Space.s1) {
            Text(verbatim: "Lower A")
                .bedrockType(.title3)
                .foregroundStyle(Colors.text)
            Text(verbatim: "5 × 5 at 80 kg")
                .bedrockType(.callout.numeric)
                .foregroundStyle(Colors.textMuted)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Space.s4)
        .cardSurface()
        .padding(Space.s4)
        .frame(maxHeight: .infinity)
        .background(Colors.bg)
        .bedrockRoot()
    }
}

#Preview("Light") {
    CardSurfacePreview()
        .preferredColorScheme(.light)
}

#Preview("Dark") {
    CardSurfacePreview()
        .preferredColorScheme(.dark)
}
