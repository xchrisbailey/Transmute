import SwiftUI

extension View {
    /// Bedrock at a render root: the platform's font set and the primary tint. Both are
    /// environment values, so every root that SwiftUI draws on its own needs this: each scene
    /// and window, each widget view, each Live Activity region and each App Intent snippet.
    ///
    /// The watch keeps the system font for words (SF Compact) and Geist Mono for figures.
    public func bedrockRoot() -> some View {
        #if os(watchOS)
            bedrockFontSet(FontSet.geist.monoOnly)
                .tint(Colors.primary)
        #else
            bedrockFontSet(.geist)
                .tint(Colors.primary)
        #endif
    }
}
