import SwiftData
import SwiftUI
import TransmuteCore
import TransmuteUI

struct SessionBar: View {
    let workout: Workout
    let current: LoggedSet?
    let exerciseName: String?
    /// Offers "Start rest" between sets, for when rest doesn't start by itself.
    var offersRest = false
    let onLog: () -> Void
    let onFinish: () -> Void

    var body: some View {
        VStack(spacing: Space.s3) {
            if let end = workout.restEndsAt, end > .now {
                RestTimer(workout: workout, end: end)
            } else if let current, let exerciseName {
                HStack {
                    Text(
                        verbatim:
                            "\(exerciseName) · \(String(localized: LogCopy.setOf(current.order + 1, of: current.exercise?.orderedSets.count ?? 1)))"
                    )
                    .bedrockType(.callout)
                    .foregroundStyle(Colors.textMuted)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    if offersRest, let rest = WorkoutSession.restToStart(in: workout) {
                        startRestButton(rest)
                    }
                }
            } else {
                Text(LogCopy.allLogged)
                    .bedrockType(.callout)
                    .foregroundStyle(Colors.textMuted)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            if current != nil {
                Button(action: onLog) {
                    Label {
                        Text(Copy.logSet)
                    } icon: {
                        Image(systemName: "checkmark")
                    }
                    .bedrockType(.title3)
                    .primaryButtonLabel()
                    .frame(maxWidth: .infinity, minHeight: 52)
                }
                .buttonStyle(.borderedProminent)
                .accessibilityInputLabels([Text(LogCopy.logSetVoiceControl), Text(Copy.logSet)])
            } else {
                Button(action: onFinish) {
                    Text(LogCopy.finish)
                        .bedrockType(.title3)
                        .primaryButtonLabel()
                        .frame(maxWidth: .infinity, minHeight: 52)
                }
                .buttonStyle(.borderedProminent)
                .accessibilityInputLabels([Text(LogCopy.finishVoiceControl), Text(LogCopy.finish)])
            }
        }
        .padding(Space.s4)
        .glassEffect(.regular, in: .rect(cornerRadius: Radius.lg))
        .padding(.horizontal, Space.s4)
        #if os(macOS)
            // The Mac shows the session in a sheet, which has no bottom safe area to lift the
            // panel off its edge.
            .padding(.bottom, Space.s4)
        #endif
    }

    private func startRestButton(_ seconds: TimeInterval) -> some View {
        Button {
            WorkoutSession.startRest(seconds, in: workout)
        } label: {
            Label {
                Text(LogCopy.startRest)
            } icon: {
                Image(systemName: "timer")
            }
            .bedrockType(.callout)
            .frame(minHeight: 44)
        }
        .buttonStyle(.borderless)
        .accessibilityValue(Text(verbatim: Units.clock(seconds: seconds)))
    }
}

struct RestTimer: View {
    let workout: Workout
    let end: Date

    var body: some View {
        HStack(spacing: Space.s3) {
            TimelineView(.periodic(from: .now, by: 1)) { context in
                let remaining = max(0, end.timeIntervalSince(context.date))
                let total = max(workout.restSeconds ?? remaining, 1)
                HStack(spacing: Space.s3) {
                    ZStack {
                        Circle().stroke(Colors.border, lineWidth: 5)
                        Circle()
                            .trim(from: 0, to: remaining / total)
                            .stroke(Colors.accent, style: StrokeStyle(lineWidth: 5, lineCap: .round))
                            .rotationEffect(.degrees(-90))
                    }
                    .frame(width: 36, height: 36)
                    .accessibilityHidden(true)
                    Text(Copy.rest(Units.clock(seconds: remaining.rounded(.up))))
                        .bedrockType(.title2.numeric)
                        .foregroundStyle(Colors.accentText)
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                        .fixedSize(horizontal: true, vertical: false)
                        .motionContentTransition(.numericText(countsDown: true))
                }
            }
            Spacer()
            restButton("minus", label: LogCopy.lessRest, spoken: Copy.lessRestSpoken) {
                WorkoutSession.adjustRest(by: -15, in: workout)
            }
            restButton("plus", label: LogCopy.addRest, spoken: Copy.addRestSpoken) {
                WorkoutSession.adjustRest(by: 15, in: workout)
            }
            restButton("forward.end", label: LogCopy.skipRest, spoken: Copy.skipRestSpoken) {
                WorkoutSession.startRest(nil, in: workout)
            }
        }
    }

    private func restButton(
        _ symbol: String, label: LocalizedStringResource, spoken: LocalizedStringResource,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Image(systemName: "\(symbol).circle")
                .bedrockType(.title2)
                .frame(width: 44, height: 44)
        }
        .buttonStyle(.borderless)
        .accessibilityLabel(Text(label))
        .accessibilityInputLabels([Text(spoken), Text(label)])
    }
}

struct TimedSet: View {
    let set: LoggedSet
    let rounds: Int
    let work: Double
    let rest: Double
    let onDone: () -> Void

    @State private var startedAt: Date?
    @State private var phaseChanges = 0

    var body: some View {
        if let startedAt {
            TimelineView(.periodic(from: startedAt, by: 0.25)) { context in
                let phase = IntervalPhase.at(
                    context.date.timeIntervalSince(startedAt), rounds: rounds, work: work, rest: rest)
                HStack {
                    VStack(alignment: .leading) {
                        Text(phase.isWork ? LogCopy.work : LogCopy.intervalRest)
                            .bedrockType(.caption)
                            .foregroundStyle(phase.isWork ? Colors.accentText : Colors.textMuted)
                        if rounds > 1 {
                            Text(LogCopy.round(phase.round, of: rounds))
                                .bedrockType(.caption)
                                .foregroundStyle(Colors.textMuted)
                        }
                    }
                    Spacer()
                    Text(verbatim: Units.clock(seconds: phase.remaining.rounded(.up)))
                        .bedrockType(.display.numeric)
                        .foregroundStyle(Colors.text)
                    Button {
                        self.startedAt = nil
                    } label: {
                        Image(systemName: "stop.circle.fill")
                            .bedrockType(.title1)
                            .frame(width: 44, height: 44)
                    }
                    .buttonStyle(.borderless)
                    .accessibilityLabel(Text(LogCopy.stop))
                }
                .onChange(of: phase.index) { _, _ in
                    phaseChanges += 1
                    if phase.isFinished {
                        self.startedAt = nil
                        onDone()
                    }
                }
            }
            .sensoryFeedback(.impact(weight: .heavy), trigger: phaseChanges)
        } else {
            Button {
                startedAt = .now
            } label: {
                Label {
                    Text(LogCopy.start)
                        .bedrockType(.body)
                } icon: {
                    Image(systemName: "timer")
                }
                .foregroundStyle(Colors.primaryText)
                .frame(maxWidth: .infinity, minHeight: 44)
            }
            .buttonStyle(.bordered)
        }
    }
}

struct IntervalPhase: Equatable {
    var round: Int
    var isWork: Bool
    var remaining: Double
    var isFinished: Bool
    /// Counts up through every work and rest phase, so a view can react to each change.
    var index: Int

    static func at(_ elapsed: Double, rounds: Int, work: Double, rest: Double) -> IntervalPhase {
        let rounds = max(rounds, 1)
        let cycle = work + rest
        let total = cycle * Double(rounds) - rest
        guard elapsed < total, cycle > 0 else {
            return IntervalPhase(round: rounds, isWork: false, remaining: 0, isFinished: true, index: rounds * 2)
        }
        let round = min(Int(elapsed / cycle), rounds - 1)
        let into = elapsed - Double(round) * cycle
        let isWork = into < work
        return IntervalPhase(
            round: round + 1, isWork: isWork, remaining: isWork ? work - into : cycle - into, isFinished: false,
            index: round * 2 + (isWork ? 0 : 1))
    }
}
