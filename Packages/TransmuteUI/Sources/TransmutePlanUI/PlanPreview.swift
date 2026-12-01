import SwiftUI
import TransmuteCore
import TransmuteIntelligence
import TransmuteUI

struct PlanPreview: View {
    let plan: BrewedPlan
    let units: Units
    var library = ExerciseLibrary.bundled
    @Environment(\.effortDisplay) private var effort

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s4) {
            Text(verbatim: plan.name)
                .bedrockType(.title1)
                .foregroundStyle(Colors.text)
                .accessibilityAddTraits(.isHeader)
            Text(verbatim: plan.goalSummary)
                .bedrockType(.title3)
                .foregroundStyle(Colors.textMuted)
            Text(Copy.whyThisPlan(plan.rationale))
                .bedrockType(.body)
                .foregroundStyle(Colors.text)
            PhaseBar(phases: plan.phases, weekCount: plan.weekCount)
            Text(BrewCopy.week(1))
                .bedrockType(.title3)
                .foregroundStyle(Colors.text)
                .accessibilityAddTraits(.isHeader)
            ForEach(plan.days(inWeek: 1), id: \.weekday) { day in
                VStack(alignment: .leading, spacing: Space.s2) {
                    HStack(alignment: .firstTextBaseline) {
                        Text(verbatim: "\(TrainingBrief.weekdayName(day.weekday)) · \(day.focus)")
                            .bedrockType(.title3)
                            .foregroundStyle(Colors.text)
                        Spacer()
                        Text(BrewCopy.minutes(Int(PlanAssembler.estimatedMinutes(day.exercises).rounded())))
                            .bedrockType(.caption)
                            .foregroundStyle(Colors.textMuted)
                    }
                    if !day.why.isEmpty {
                        Text(verbatim: day.why)
                            .bedrockType(.callout)
                            .foregroundStyle(Colors.textMuted)
                    }
                    ForEach(Array(day.exercises.enumerated()), id: \.offset) { _, exercise in
                        LabeledContent {
                            Text(verbatim: SetTargets(exercise.sets).summary(units: units, showing: effort))
                                .bedrockType(.body.numeric)
                                .foregroundStyle(Colors.text)
                        } label: {
                            Text(verbatim: library.exercise(id: exercise.exerciseID)?.name ?? exercise.exerciseID)
                                .bedrockType(.body)
                                .foregroundStyle(Colors.text)
                        }
                    }
                }
                .padding(Space.s4)
                .cardSurface()
            }
        }
    }
}

public struct PhaseBar: View {
    let phases: [PlanPhase]
    let weekCount: Int
    var currentWeek: Int?

    public init(phases: [PlanPhase], weekCount: Int, currentWeek: Int? = nil) {
        self.phases = phases
        self.weekCount = weekCount
        self.currentWeek = currentWeek
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: Space.s2) {
            GeometryReader { proxy in
                HStack(spacing: Space.s1) {
                    ForEach(phases, id: \.firstWeek) { phase in
                        RoundedRectangle(cornerRadius: Radius.xs)
                            .fill(fill(for: phase))
                            .frame(
                                width: max(
                                    8,
                                    (proxy.size.width - CGFloat(phases.count - 1) * Space.s1)
                                        * CGFloat(phase.weeks.count) / CGFloat(max(1, weekCount))))
                    }
                }
            }
            .frame(height: 8)
            .accessibilityHidden(true)
            ViewThatFits(in: .horizontal) {
                HStack(spacing: Space.s3) { labels }
                VStack(alignment: .leading, spacing: Space.s1) { labels }
            }
        }
        .accessibilityElement(children: .combine)
    }

    private var labels: some View {
        ForEach(phases, id: \.firstWeek) { phase in
            Text(
                verbatim:
                    "\(phase.name) \(phase.firstWeek == phase.lastWeek ? "\(phase.firstWeek)" : "\(phase.firstWeek)–\(phase.lastWeek)")"
            )
            .bedrockType(.caption)
            .foregroundStyle(currentWeek.map(phase.weeks.contains) == true ? Colors.text : Colors.textMuted)
        }
    }

    private func fill(for phase: PlanPhase) -> Color {
        if let currentWeek, phase.weeks.contains(currentWeek) { return Colors.accent }
        return phase.isDeload ? Colors.bgMuted : Colors.primary
    }
}
