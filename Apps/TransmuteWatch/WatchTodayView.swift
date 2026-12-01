import SwiftUI
import TransmuteCore
import TransmuteUI

struct WatchTodayView: View {
    let plan: Plan?
    let units: Units
    let library: ExerciseLibrary
    let onStart: (PlanDay) -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.s3) {
                if let plan {
                    planned(TodayPlan(plan: plan), in: plan)
                } else {
                    empty
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, Space.s1)
        }
        .background(Colors.bg)
        .navigationTitle(Text(WatchCopy.today))
    }

    @ViewBuilder private func planned(_ today: TodayPlan, in plan: Plan) -> some View {
        if let day = today.day {
            title(day.focus)
            if today.isDone {
                note(WatchCopy.doneToday)
                if let next = today.next {
                    note(nextLine(next, in: plan))
                }
            } else {
                Button {
                    onStart(day)
                } label: {
                    Text(WatchCopy.start)
                        .foregroundStyle(Colors.onPrimary)
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
            }
            ForEach(day.orderedExercises) { planned in
                exerciseRow(planned)
            }
        } else {
            title(String(localized: WatchCopy.restDay))
            if let next = today.next {
                note(nextLine(next, in: plan))
            } else {
                note(WatchCopy.planEnded)
            }
        }
    }

    private var empty: some View {
        VStack(spacing: Space.s2) {
            Image("Mark")
                .resizable()
                .scaledToFit()
                .frame(width: 44, height: 44)
                .accessibilityHidden(true)
            Text(WatchCopy.noPlan)
                .bedrockType(.body)
                .multilineTextAlignment(.center)
                .foregroundStyle(Colors.textMuted)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, Space.s3)
    }

    private func title(_ text: String) -> some View {
        Text(verbatim: text)
            .bedrockType(.title3)
            .foregroundStyle(Colors.text)
            .accessibilityAddTraits(.isHeader)
    }

    private func note(_ text: LocalizedStringResource) -> some View {
        Text(text)
            .bedrockType(.callout)
            .foregroundStyle(Colors.textMuted)
    }

    private func nextLine(_ day: PlanDay, in plan: Plan) -> LocalizedStringResource {
        WatchCopy.next(day.focus, on: PlanCalendar(plan: plan).date(of: day).formatted(.dateTime.weekday(.wide)))
    }

    private func exerciseRow(_ planned: PlannedExercise) -> some View {
        VStack(alignment: .leading, spacing: Space.s1) {
            Text(verbatim: library.exercise(id: planned.exerciseID)?.name ?? planned.exerciseID)
                .bedrockType(.callout)
                .foregroundStyle(Colors.text)
            Text(verbatim: WatchTargets.summary(of: planned.orderedSets, units: units))
                .bedrockType(.caption.numeric)
                .foregroundStyle(Colors.textMuted)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Space.s2)
        .cardSurface()
        .accessibilityElement(children: .combine)
    }
}

enum WatchTargets {
    static func summary(of sets: [PlannedSet], units: Units) -> String {
        let working = sets.filter { !$0.isWarmUp }
        guard let first = working.first ?? sets.first else { return "" }
        let count = max(working.count, 1)
        var text: String
        if let rounds = first.rounds, let seconds = first.targetSeconds {
            text = "\(rounds) × \(Units.clock(seconds: seconds))"
        } else if let reps = first.targetReps {
            text = "\(count) × \(reps)"
        } else if let meters = first.targetMeters {
            text = "\(count) × \(units.formatDistance(meters: meters))"
        } else if let seconds = first.targetSeconds {
            text = "\(count) × \(Units.clock(seconds: seconds))"
        } else {
            text = "\(count)"
        }
        if let load = first.targetLoadKg {
            text += " · \(units.formatWeight(kg: load))"
        }
        return text
    }
}
