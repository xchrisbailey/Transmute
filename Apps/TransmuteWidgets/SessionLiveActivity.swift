import ActivityKit
import SwiftUI
import TransmuteUI
import WidgetKit

struct SessionLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: SessionActivityAttributes.self) { context in
            LockScreenView(state: context.state)
                .padding()
                .bedrockRoot()
                .activityBackgroundTint(Colors.bg)
                .activitySystemActionForegroundColor(Colors.text)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    Image(systemName: "dumbbell.fill")
                        .foregroundStyle(Colors.primary)
                        .accessibilityHidden(true)
                        .islandRoot()
                }
                DynamicIslandExpandedRegion(.trailing) {
                    RestCountdown(state: context.state, style: .title2.numeric)
                        .islandRoot()
                }
                DynamicIslandExpandedRegion(.bottom) {
                    SetLine(state: context.state)
                        .islandRoot()
                }
            } compactLeading: {
                Text(verbatim: "\(context.state.setNumber)/\(context.state.setCount)")
                    .bedrockType(.callout.numeric)
                    .foregroundStyle(Colors.text)
                    .islandRoot()
            } compactTrailing: {
                RestCountdown(state: context.state, style: .callout.numeric)
                    .islandRoot()
            } minimal: {
                MinimalRest(state: context.state)
                    .islandRoot()
            }
        }
    }
}

extension View {
    /// Each Dynamic Island region is its own render root, and the island is always black, so
    /// Bedrock's colours resolve to their dark values whatever the phone's appearance.
    fileprivate func islandRoot() -> some View {
        bedrockRoot()
            .environment(\.colorScheme, .dark)
    }
}

/// The rest ring when there's a rest running, otherwise the session's symbol.
private struct MinimalRest: View {
    let state: SessionActivityAttributes.ContentState

    var body: some View {
        if let interval = state.restInterval {
            ProgressView(timerInterval: interval, countsDown: true) {
                EmptyView()
            } currentValueLabel: {
                EmptyView()
            }
            .progressViewStyle(.circular)
            .tint(Colors.accent)
        } else {
            Image(systemName: "dumbbell.fill")
                .foregroundStyle(Colors.primary)
        }
    }
}

private struct LockScreenView: View {
    let state: SessionActivityAttributes.ContentState

    var body: some View {
        HStack {
            SetLine(state: state)
            Spacer()
            RestCountdown(state: state, style: .display.numeric)
        }
    }
}

private struct SetLine: View {
    let state: SessionActivityAttributes.ContentState

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s1) {
            Text(verbatim: state.exercise)
                .bedrockType(.title3)
                .foregroundStyle(Colors.text)
                .lineLimit(1)
            if state.setCount > 0 {
                Text(WidgetCopy.setOf(state.setNumber, of: state.setCount))
                    .bedrockType(.callout)
                    .foregroundStyle(Colors.textMuted)
            }
        }
    }
}

private struct RestCountdown: View {
    let state: SessionActivityAttributes.ContentState
    let style: TypeStyle

    var body: some View {
        if let interval = state.restInterval {
            Text(timerInterval: interval, countsDown: true)
                .bedrockType(style)
                .foregroundStyle(Colors.accentText)
                .multilineTextAlignment(.trailing)
                .frame(maxWidth: style.size * 3.2)
                .accessibilityLabel(Text(WidgetCopy.rest))
        }
    }
}

enum WidgetCopy {
    static func setOf(_ number: Int, of total: Int) -> LocalizedStringResource {
        LocalizedStringResource(
            "plain.session.setOf", defaultValue: "Set \(number) of \(total)", bundle: .main,
            comment: "plain. Which set this is, e.g. Set 2 of 4.")
    }

    static let rest = LocalizedStringResource(
        "plain.session.intervalRest", defaultValue: "Rest", bundle: .main,
        comment: "plain. Interval phase.")
}
