import SwiftUI
import TransmuteUI

struct WatchHeartRate: View {
    let bpm: Double?

    var body: some View {
        if let bpm {
            HStack(spacing: Space.s1) {
                // Heart rate isn't an error, so the glyph takes the rose ramp, not a signal colour.
                Image(systemName: "heart.fill")
                    .imageScale(.small)
                    .foregroundStyle(Palette.rose500)
                Text(verbatim: "\(Int(bpm.rounded()))")
                    .bedrockType(.caption.numeric)
                    .foregroundStyle(Colors.text)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(WatchCopy.heartRate))
            .accessibilityValue(Text(WatchCopy.beatsPerMinute(Int(bpm.rounded()))))
        }
    }
}
