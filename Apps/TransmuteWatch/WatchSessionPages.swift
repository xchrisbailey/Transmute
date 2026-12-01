import SwiftUI
import TransmuteCore
import TransmuteUI
import WatchKit

struct WatchControlsView: View {
    let session: WatchSession
    let onReturn: () -> Void

    @State private var confirmsFinish = false
    @State private var confirmsDiscard = false

    var body: some View {
        ScrollView {
            VStack(spacing: Space.s2) {
                Button {
                    if session.snapshot.current == nil {
                        session.perform(.finish(at: .now))
                    } else {
                        confirmsFinish = true
                    }
                } label: {
                    label(WatchCopy.finish, "flag.checkered")
                        .foregroundStyle(Colors.onPrimary)
                }
                .buttonStyle(.borderedProminent)
                if let ref = session.snapshot.current {
                    Button {
                        session.perform(.setSkipped(exerciseOrder: ref.exerciseOrder, true))
                        onReturn()
                    } label: {
                        label(WatchCopy.skipExercise, "forward.end")
                    }
                }
                Button {
                    WKInterfaceDevice.current().enableWaterLock()
                    onReturn()
                } label: {
                    label(WatchCopy.waterLock, "drop.fill")
                }
                .accessibilityHint(Text(WatchCopy.waterLockHint))
                Button(role: .destructive) {
                    confirmsDiscard = true
                } label: {
                    label(WatchCopy.discard, "trash")
                        .foregroundStyle(Colors.dangerText)
                }
            }
            .padding(.horizontal, Space.s1)
        }
        .confirmationDialog(Text(WatchCopy.finishConfirm), isPresented: $confirmsFinish, titleVisibility: .visible) {
            Button {
                session.perform(.finish(at: .now))
            } label: {
                Text(WatchCopy.finish)
            }
            Button(role: .cancel) {
            } label: {
                Text(WatchCopy.keepGoing)
            }
        }
        .confirmationDialog(Text(WatchCopy.discardConfirm), isPresented: $confirmsDiscard, titleVisibility: .visible) {
            Button(role: .destructive) {
                session.perform(.discard)
            } label: {
                Text(WatchCopy.discard)
            }
            Button(role: .cancel) {
            } label: {
                Text(WatchCopy.keepGoing)
            }
        }
    }

    private func label(_ text: LocalizedStringResource, _ symbol: String) -> some View {
        Label {
            Text(text)
        } icon: {
            Image(systemName: symbol)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct WatchExercisesView: View {
    let snapshot: SessionSnapshot

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.s2) {
                Text(WatchCopy.exercises)
                    .bedrockType(.callout)
                    .foregroundStyle(Colors.textMuted)
                    .accessibilityAddTraits(.isHeader)
                ForEach(snapshot.exercises, id: \.order) { exercise in
                    row(exercise)
                }
            }
            .padding(.horizontal, Space.s1)
        }
    }

    private func row(_ exercise: SessionSnapshot.Exercise) -> some View {
        let done = exercise.sets.filter(\.isCompleted).count
        let isDone = done == exercise.sets.count && done > 0
        let isCurrent = snapshot.current?.exerciseOrder == exercise.order
        return HStack(alignment: .firstTextBaseline) {
            VStack(alignment: .leading, spacing: Space.s1) {
                Text(verbatim: exercise.name)
                    .bedrockType(.callout)
                    .foregroundStyle(Colors.text)
                Text(exercise.isSkipped ? WatchCopy.skipped : WatchCopy.setsLogged(done, of: exercise.sets.count))
                    .bedrockType(.caption)
                    .foregroundStyle(Colors.textMuted)
            }
            Spacer(minLength: Space.s1)
            if isDone {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundStyle(Colors.success)
            } else if isCurrent {
                Image(systemName: "arrowtriangle.left.fill")
                    .imageScale(.small)
                    .foregroundStyle(Colors.accent)
            }
        }
        .padding(Space.s2)
        .cardSurface()
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(isCurrent ? .isSelected : [])
    }
}

struct WatchSummaryView: View {
    let session: WatchSession
    let summary: WorkoutSummary
    let units: Units
    let onDone: () -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.s2) {
                Text(WatchCopy.workoutDone)
                    .bedrockType(.title3)
                    .foregroundStyle(Colors.text)
                    .accessibilityAddTraits(.isHeader)
                figure(WatchCopy.sets, "\(summary.sets)")
                if summary.volumeKg > 0 {
                    figure(WatchCopy.volume, units.formatWeight(kg: summary.volumeKg))
                }
                figure(WatchCopy.duration, Units.clock(seconds: summary.duration))
                if let bpm = session.live.averageHeartRate {
                    figure(WatchCopy.averageHeartRate, "\(Int(bpm.rounded()))")
                }
                if let energy = session.live.activeEnergyKcal {
                    figure(WatchCopy.energy, "\(Int(energy.rounded())) kcal")
                }
                if session.isSavedToHealth {
                    Label {
                        Text(WatchCopy.savedToHealth)
                    } icon: {
                        Image(systemName: "heart.fill")
                    }
                    .bedrockType(.caption)
                    .foregroundStyle(Colors.textMuted)
                }
                Button(action: onDone) {
                    Text(WatchCopy.done)
                        .foregroundStyle(Colors.onPrimary)
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
            }
            .padding(.horizontal, Space.s1)
        }
    }

    private func figure(_ label: LocalizedStringResource, _ value: String) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text(label)
                .bedrockType(.callout)
                .foregroundStyle(Colors.textMuted)
            Spacer()
            Text(verbatim: value)
                .bedrockType(.title2.numeric)
                .foregroundStyle(Colors.text)
        }
        .accessibilityElement(children: .combine)
    }
}
