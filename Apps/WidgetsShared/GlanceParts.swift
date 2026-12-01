import SwiftUI
import TransmuteCore
import TransmuteUI
import WidgetKit

/// The mark. On tinted faces and Home Screens it's desaturated and takes the tint, so it
/// needs no template copy.
struct WidgetMark: View {
    var body: some View {
        Image("Mark")
            .resizable()
            .widgetAccentedRenderingMode(.accentedDesaturated)
            .scaledToFit()
    }
}

/// This week's sessions as a row of pills: filled for a session done, an outline for one
/// still to do, so the count reads without colour. Sits beside the figure, never alone.
struct WeekPills: View {
    let week: TodayGlance.Week
    var height: CGFloat = 5

    var body: some View {
        HStack(spacing: Space.s1) {
            ForEach(0..<max(week.planned, 0), id: \.self) { index in
                if index < week.done {
                    Capsule()
                        .fill(Colors.success)
                        .widgetAccentable()
                } else {
                    Capsule()
                        .strokeBorder(Colors.borderStrong, lineWidth: 1)
                }
            }
        }
        .frame(height: height)
        .accessibilityHidden(true)
    }
}

struct StreakLabel: View {
    @Environment(\.bedrockFontSet) private var fontSet
    @Environment(\.legibilityWeight) private var legibilityWeight
    let weeks: Int
    var isShort = false
    var style: TypeStyle = .caption

    var body: some View {
        HStack(spacing: Space.s1) {
            Image(systemName: "flame.fill")
                .foregroundStyle(Colors.accent)
                .widgetAccentable()
            Text(text)
                .monospacedDigit()
        }
        .bedrockType(style)
        .lineLimit(1)
    }

    /// The words as the catalog orders them, with the number picked out in the style's figures.
    /// A run of an attributed string can't take a view modifier, so it takes the font itself.
    private var text: AttributedString {
        let words = String(localized: isShort ? GlanceCopy.streakShort(weeks: weeks) : GlanceCopy.streak(weeks: weeks))
        var text = AttributedString(words)
        if let figure = text.range(of: weeks.formatted()) {
            text[figure].font = Font.bedrock(style.numeric, fontSet: fontSet, bold: legibilityWeight == .bold)
        }
        return text
    }
}

extension TodayGlance {
    /// No plan, and no workout going: there's only the app to point at.
    var isEmpty: Bool {
        day == .nothingPlanned && !isRunning
    }

    /// There's a session today that hasn't been started.
    var isToDo: Bool {
        sessionName != nil && !isDone && !isRunning
    }

    static let sample = TodayGlance(
        day: .session("Lower A"),
        nextLift: NextLift(
            name: "Bench press", sets: 5, amount: "5", load: "80 kg", spokenAmount: "5", spokenLoad: "80 kilograms"),
        streakWeeks: 3, week: Week(done: 1, planned: 3))
}
