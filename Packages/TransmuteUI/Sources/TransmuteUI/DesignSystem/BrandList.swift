import SwiftUI

/// A `List` on Bedrock's paper canvas, with its rows on the surface colour. Without it rows take
/// the system's grouped greys.
///
/// The row colour is set on the content, because `.listRowBackground` on the `List` itself does
/// nothing. A row that sets its own, such as a button on `Color.clear`, keeps it.
public struct BrandList<Content: View>: View {
    private let content: Content

    public init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    public var body: some View {
        List {
            Group { content }
                .listRowBackground(Colors.bgSurface)
        }
        .scrollContentBackground(.hidden)
        .background(Colors.bg)
    }
}

/// A `Form` on Bedrock's paper canvas. See `BrandList`.
public struct BrandForm<Content: View>: View {
    private let content: Content

    public init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    public var body: some View {
        Form {
            Group { content }
                .listRowBackground(Colors.bgSurface)
        }
        .scrollContentBackground(.hidden)
        .background(Colors.bg)
    }
}
