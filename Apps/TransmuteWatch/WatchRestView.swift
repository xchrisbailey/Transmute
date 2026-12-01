import SwiftUI
import TransmuteCore
import TransmuteUI

struct WatchRestView: View {
    let session: WatchSession
    let end: Date

    private var snapshot: SessionSnapshot { session.snapshot }

    var body: some View {
        VStack(spacing: Space.s1) {
            TimelineView(.periodic(from: .now, by: 0.5)) { context in
                let remaining = max(0, end.timeIntervalSince(context.date))
                let total = max(snapshot.restSeconds ?? remaining, 1)
                ZStack {
                    Circle()
                        .stroke(Colors.bgSubtle, lineWidth: 8)
                    Circle()
                        .trim(from: 0, to: remaining / total)
                        .stroke(Colors.accent, style: StrokeStyle(lineWidth: 8, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                    VStack(spacing: Space.s0) {
                        Text(verbatim: Units.clock(seconds: remaining.rounded(.up)))
                            .bedrockType(.hero.numeric)
                            .foregroundStyle(Colors.accentText)
                            .lineLimit(1)
                            // A rest of ten minutes or more has to fit inside a 40mm ring.
                            .minimumScaleFactor(0.4)
                            .motionContentTransition(.numericText(countsDown: true))
                        Text(WatchCopy.rest)
                            .bedrockType(.caption)
                            .foregroundStyle(Colors.textMuted)
                    }
                    .padding(.horizontal, Space.s4)
                }
                // Square, so the clock's padding is measured from the ring rather than the
                // screen's width, and a hero-sized clock scales down inside the ring.
                .aspectRatio(1, contentMode: .fit)
                .padding(Space.s1)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text(WatchCopy.rest))
                .accessibilityValue(Text(verbatim: Units.clock(seconds: remaining.rounded(.up))))
            }
            HStack(spacing: Space.s1) {
                cornerButton(WatchCopy.addRest) {
                    session.perform(.adjustRest(by: 15, at: .now))
                } label: {
                    Text(verbatim: "+15")
                        .bedrockType(.code)
                }
                Group {
                    if let next {
                        Text(WatchCopy.nextSet(next))
                    } else {
                        Color.clear
                    }
                }
                .bedrockType(.caption)
                .foregroundStyle(Colors.textMuted)
                .lineLimit(2)
                .multilineTextAlignment(.center)
                .minimumScaleFactor(0.7)
                .frame(maxWidth: .infinity)
                cornerButton(WatchCopy.skipRest) {
                    session.perform(.startRest(seconds: nil, at: .now))
                } label: {
                    Image(systemName: "forward.end.fill")
                }
            }
        }
        .padding(.horizontal, Space.s1)
    }

    private func cornerButton(
        _ name: LocalizedStringResource, action: @escaping () -> Void, @ViewBuilder label: () -> some View
    ) -> some View {
        Button(action: action) {
            label()
                .foregroundStyle(Colors.text)
                .frame(width: 40, height: 40)
                .background(Colors.bgSubtle, in: .circle)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(name))
    }

    private var next: String? {
        snapshot.current.flatMap { snapshot.exercise(at: $0)?.name }
    }
}
