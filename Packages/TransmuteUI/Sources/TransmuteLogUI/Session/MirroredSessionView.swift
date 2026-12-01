import SwiftUI
import TransmuteCore
import TransmuteUI

extension EnvironmentValues {
    /// The link to the watch during a workout. `nil` where there's no watch to link to:
    /// the Mac and previews.
    @Entry public var sessionLink: SessionLink?
}

public struct MirroredSessionView: View {
    let link: SessionLink
    let units: Units
    let onHide: () -> Void

    @State private var values = SetValues()
    @State private var confirmsFinish = false

    public init(link: SessionLink, units: Units, onHide: @escaping () -> Void) {
        self.link = link
        self.units = units
        self.onHide = onHide
    }

    private var snapshot: SessionSnapshot? { link.mirrored }

    public var body: some View {
        NavigationStack {
            BrandList {
                if let bpm = link.remoteHeartRate, snapshot?.isFinished == false {
                    heartRate(bpm)
                }
                ForEach(snapshot?.exercises ?? [], id: \.order) { exercise in
                    Section {
                        ForEach(Array(exercise.sets.enumerated()), id: \.element.order) { index, set in
                            row(set, number: index + 1, in: exercise)
                        }
                    } header: {
                        Text(verbatim: exercise.name)
                            .bedrockType(.caption)
                            .foregroundStyle(Colors.textMuted)
                    }
                }
            }
            .safeAreaBar(edge: .bottom) { bar }
            .navigationTitle(Text(verbatim: snapshot?.title ?? ""))
            #if os(iOS)
                .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(action: onHide) {
                        Label {
                            Text(LogCopy.minimise)
                        } icon: {
                            Image(systemName: "chevron.down")
                        }
                    }
                }
                if snapshot?.isFinished == false {
                    ToolbarItem(placement: .confirmationAction) {
                        Button {
                            if snapshot?.current == nil {
                                link.send(.finish(at: .now))
                            } else {
                                confirmsFinish = true
                            }
                        } label: {
                            Text(LogCopy.finish)
                        }
                    }
                }
            }
            .confirmationDialog(
                Text(LogCopy.finishConfirm), isPresented: $confirmsFinish, titleVisibility: .visible
            ) {
                Button {
                    link.send(.finish(at: .now))
                } label: {
                    Text(LogCopy.finish)
                }
                Button(role: .cancel) {
                } label: {
                    Text(LogCopy.keepGoing)
                }
            }
        }
        .task(id: snapshot?.restEndsAt) {
            await announceRest()
        }
        .onChange(of: snapshot?.current, initial: true) {
            values = snapshot?.currentSet.map(SetValues.init) ?? SetValues()
        }
        .onChange(of: snapshot == nil) { _, isGone in
            // Discarded on the watch, or the watch went out of reach.
            if isGone { onHide() }
        }
    }

    /// Tells VoiceOver how much rest is left, the way the session screen does for its own
    /// rest. The watch owns the workout, so this only speaks: the watch clears the timer.
    private func announceRest() async {
        guard let end = snapshot?.restEndsAt, end > .now else { return }
        _ = await RestAnnouncer.countdown(until: end)
    }

    private func heartRate(_ bpm: Double) -> some View {
        Label {
            Text(verbatim: "\(Int(bpm.rounded()))")
                .bedrockType(.title2.numeric)
                .foregroundStyle(Colors.text)
        } icon: {
            Image(systemName: "heart.fill")
                .foregroundStyle(Palette.rose500)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(LogCopy.heartRate(Int(bpm.rounded()))))
    }

    private func row(_ set: SessionSnapshot.Set, number: Int, in exercise: SessionSnapshot.Exercise) -> some View {
        let dial = dial(for: exercise)
        let numbers = dial.fields.map { field in
            let text = dial.text(for: field, in: SetValues(set))
            return field == .weight ? "\(text) \(units.weightSymbol)" : text
        }
        let isCurrent = snapshot?.current == SetRef(exerciseOrder: exercise.order, setOrder: set.order)
        return HStack {
            Text(verbatim: set.isWarmUp ? "W" : "\(number)")
                .bedrockType(.title3.numeric)
                .foregroundStyle(Colors.textMuted)
                .frame(width: 44, alignment: .leading)
            Text(verbatim: numbers.joined(separator: " × "))
                .bedrockType(.title2.numeric)
                .foregroundStyle(Colors.text)
            Spacer()
            Image(systemName: set.isCompleted ? "checkmark.circle.fill" : isCurrent ? "circle.dotted" : "circle")
                .foregroundStyle(
                    set.isCompleted ? Colors.success : isCurrent ? Colors.accent : Colors.borderStrong)
        }
        .frame(minHeight: 44)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(
            Text(verbatim: "\(String(localized: LogCopy.set)) \(number), \(numbers.joined(separator: ", "))")
        )
        .accessibilityValue(Text(set.isCompleted ? LogCopy.logged : LogCopy.notLogged))
    }

    private func dial(for exercise: SessionSnapshot.Exercise) -> SetDial {
        let known = ExerciseLibrary.bundled.exercise(id: exercise.exerciseID)
        return SetDial(
            tracking: exercise.tracking ?? known?.tracking ?? .weightReps, equipment: known?.allEquipment ?? [],
            units: units)
    }

    @ViewBuilder private var bar: some View {
        VStack(spacing: Space.s3) {
            Label {
                Text(LogCopy.onWatch)
            } icon: {
                Image(systemName: "applewatch")
            }
            .bedrockType(.caption)
            .foregroundStyle(Colors.textMuted)
            .frame(maxWidth: .infinity, alignment: .leading)
            if let snapshot {
                if snapshot.isFinished {
                    finished
                } else if let end = snapshot.restEndsAt, end > .now {
                    rest(until: end)
                } else if let ref = snapshot.current, let exercise = snapshot.currentExercise {
                    current(ref, in: exercise)
                } else {
                    Text(LogCopy.allLogged)
                        .bedrockType(.body)
                        .foregroundStyle(Colors.text)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    mainButton(LogCopy.finish, spoken: LogCopy.finishVoiceControl) { link.send(.finish(at: .now)) }
                }
            }
        }
        .padding(Space.s4)
        .glassEffect(.regular, in: .rect(cornerRadius: Radius.lg))
        .padding(.horizontal, Space.s4)
    }

    private var finished: some View {
        Group {
            Text(LogCopy.finishedOnWatch)
                .bedrockType(.body)
                .foregroundStyle(Colors.text)
                .frame(maxWidth: .infinity, alignment: .leading)
            mainButton(LogCopy.done) {
                link.dismissMirrored()
                onHide()
            }
        }
    }

    private func rest(until end: Date) -> some View {
        HStack {
            // Redraws when the rest ends, so the bar moves on to the next set.
            TimelineView(.explicit([end])) { _ in
                Text(timerInterval: Date.now...max(end, .now), countsDown: true)
                    .bedrockType(.title2.numeric)
                    .foregroundStyle(Colors.accentText)
                    .accessibilityLabel(Text(LogCopy.intervalRest))
            }
            Spacer()
            Button {
                link.send(.adjustRest(by: 15, at: .now))
            } label: {
                Image(systemName: "plus.circle")
                    .bedrockType(.title2)
                    .frame(width: 44, height: 44)
            }
            .accessibilityLabel(Text(LogCopy.addRest))
            .accessibilityInputLabels([Text(Copy.addRestSpoken), Text(LogCopy.addRest)])
            Button {
                link.send(.startRest(seconds: nil, at: .now))
            } label: {
                Image(systemName: "forward.end.circle")
                    .bedrockType(.title2)
                    .frame(width: 44, height: 44)
            }
            .accessibilityLabel(Text(LogCopy.skipRest))
            .accessibilityInputLabels([Text(Copy.skipRestSpoken), Text(LogCopy.skipRest)])
        }
        .buttonStyle(.borderless)
    }

    private func current(_ ref: SetRef, in exercise: SessionSnapshot.Exercise) -> some View {
        let dial = dial(for: exercise)
        return Group {
            Text(verbatim: exercise.name)
                .bedrockType(.title3)
                .foregroundStyle(Colors.text)
                .frame(maxWidth: .infinity, alignment: .leading)
            ForEach(dial.fields, id: \.self) { field in
                Stepper {
                    Text(verbatim: stepperLabel(field, dial))
                        .bedrockType(.title2.numeric)
                        .foregroundStyle(Colors.text)
                } onIncrement: {
                    values = dial.adjusting(field, by: 1, in: values)
                } onDecrement: {
                    values = dial.adjusting(field, by: -1, in: values)
                }
            }
            mainButton(Copy.logSet, spoken: LogCopy.logSetVoiceControl) {
                link.send(.logSet(ref, values, at: .now))
            }
        }
    }

    private func stepperLabel(_ field: SetField, _ dial: SetDial) -> String {
        let text = dial.text(for: field, in: values)
        switch field {
        case .weight: return "\(text) \(units.weightSymbol)"
        case .reps: return "\(text) \(String(localized: LogCopy.reps).lowercased())"
        case .seconds, .meters: return text
        }
    }

    /// `spoken` is the button's short Voice Control name, when it has one on the session screen's
    /// own bar.
    private func mainButton(
        _ title: LocalizedStringResource, spoken: LocalizedStringResource? = nil, action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Text(title)
                .bedrockType(.title3)
                .foregroundStyle(Colors.onPrimary)
                .frame(maxWidth: .infinity, minHeight: 52)
        }
        .buttonStyle(.borderedProminent)
        .accessibilityInputLabels(([spoken, title] as [LocalizedStringResource?]).compactMap { $0 }.map { Text($0) })
    }
}
