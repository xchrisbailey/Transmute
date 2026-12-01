import AppIntents
import SwiftData
import SwiftUI
import TransmuteCore
import TransmuteUI

struct TodayWorkoutIntent: AppIntent {
    static let title = LocalizedStringResource(
        "plain.shortcut.today.title", defaultValue: "What's my workout today?",
        comment: "plain. Shortcut that says today's session.")
    static let description = IntentDescription(
        LocalizedStringResource(
            "plain.shortcut.today.description",
            defaultValue: "Says today's session, its first lift and how this week is going.",
            comment: "plain. Describes the What's my workout today? shortcut in the Shortcuts app."))

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog & ShowsSnippetView {
        let glance = (try? TodayGlance.load(from: TransmuteStore.shared.mainContext)) ?? TodayGlance()
        return .result(dialog: IntentDialog(stringLiteral: ShortcutCopy.today(glance))) {
            TodaySnippet(glance: glance)
        }
    }
}

/// The answer drawn under Siri's words: the day, the lift in figures, and the week.
struct TodaySnippet: View {
    let glance: TodayGlance

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s1) {
            HStack(alignment: .firstTextBaseline) {
                Text(verbatim: ShortcutCopy.title(glance))
                    .bedrockType(.title3)
                    .foregroundStyle(Colors.text)
                Spacer()
                if let status = ShortcutCopy.status(glance) {
                    Text(status)
                        .bedrockType(.callout)
                        .foregroundStyle(Colors.textMuted)
                }
            }
            if let lift = glance.nextLift, !glance.isDone {
                // Words and figures on one line: the words stay in the sans, with its
                // figures set to a fixed width.
                Text(verbatim: lift.text)
                    .bedrockType(.callout)
                    .monospacedDigit()
                    .foregroundStyle(Colors.text)
            }
            if let week = ShortcutCopy.weekFigure(glance.week) {
                Text(verbatim: week)
                    .bedrockType(.callout)
                    .foregroundStyle(Colors.textMuted)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        // Drawn outside the app's scenes, so it needs its own root.
        .bedrockRoot()
    }
}

#Preview {
    TodaySnippet(
        glance: TodayGlance(
            day: .session("Lower A"),
            nextLift: .init(name: "Bench press", sets: 5, amount: "5", load: "80 kg"),
            week: .init(done: 1, planned: 3)))
}
