import SwiftData
import SwiftUI
import TransmuteCore
import TransmuteIntelligence
import TransmuteUI

struct PlannedExerciseView: View {
    @Bindable var planned: PlannedExercise
    let equipment: Set<Equipment>
    let units: Units

    @Environment(\.modelContext) private var context
    @State private var applyToAll = true
    @State private var showsSwap = false
    let library = ExerciseLibrary.bundled

    private var exercise: LibraryExercise? {
        library.exercise(id: planned.exerciseID)
    }

    var body: some View {
        BrandList {
            if let exercise {
                Section {
                    ForEach(exercise.cues, id: \.self) { cue in
                        Label {
                            Text(verbatim: cue)
                                .bedrockType(.body)
                                .foregroundStyle(Colors.text)
                        } icon: {
                            Image(systemName: "checkmark")
                        }
                    }
                } header: {
                    Text(PlanCopy.howTo)
                        .bedrockType(.caption)
                        .foregroundStyle(Colors.textMuted)
                }
                if !exercise.mistakes.isEmpty {
                    Section {
                        ForEach(exercise.mistakes, id: \.self) { mistake in
                            Label {
                                Text(verbatim: mistake)
                                    .bedrockType(.body)
                                    .foregroundStyle(Colors.text)
                            } icon: {
                                Image(systemName: "exclamationmark.triangle")
                            }
                        }
                    } header: {
                        Text(PlanCopy.watchFor)
                            .bedrockType(.caption)
                            .foregroundStyle(Colors.textMuted)
                    }
                }
            }
            Section {
                Toggle(isOn: $applyToAll) {
                    Text(PlanCopy.applyToAll)
                        .bedrockType(.body)
                        .foregroundStyle(Colors.text)
                }
                ForEach(Array(planned.orderedSets.enumerated()), id: \.element.persistentModelID) { index, set in
                    if !applyToAll || index == 0 {
                        SetTargetEditor(
                            number: index + 1, set: set, tracking: exercise?.tracking ?? .weightReps, units: units
                        ) { change in
                            for target in applyToAll ? planned.orderedSets : [set] {
                                change(target)
                            }
                            PlanEditor.touched(planned)
                        }
                    }
                }
                HStack {
                    Button {
                        PlanEditor.addSet(to: planned)
                    } label: {
                        Label {
                            Text(PlanCopy.addSet)
                                .bedrockType(.body)
                        } icon: {
                            Image(systemName: "plus")
                        }
                    }
                    Spacer()
                    Button(role: .destructive) {
                        PlanEditor.removeSet(from: planned, in: context)
                    } label: {
                        Label {
                            Text(PlanCopy.removeSet)
                                .bedrockType(.body)
                        } icon: {
                            Image(systemName: "minus")
                        }
                        // The destructive role draws the system red; Bedrock's danger replaces it.
                        .foregroundStyle(
                            planned.orderedSets.count > 1 ? AnyShapeStyle(Colors.dangerText) : AnyShapeStyle(.secondary)
                        )
                    }
                    .disabled(planned.orderedSets.count <= 1)
                }
                .buttonStyle(.borderless)
            } header: {
                Text(PlanCopy.targets)
                    .bedrockType(.caption)
                    .foregroundStyle(Colors.textMuted)
            }
            Section {
                Button {
                    showsSwap = true
                } label: {
                    Label {
                        Text(PlanCopy.swap)
                            .bedrockType(.body)
                    } icon: {
                        Image(systemName: "arrow.left.arrow.right")
                    }
                }
            }
        }
        .navigationTitle(Text(verbatim: exercise?.name ?? planned.exerciseID))
        .toolbar { UndoButtons() }
        .sheet(isPresented: $showsSwap) {
            SwapSheet(planned: planned, equipment: equipment)
        }
    }
}

struct SetTargetEditor: View {
    /// The set's number for its heading; nil where the fields stand for every set.
    let number: Int?
    let set: PlannedSet
    let tracking: TrackingType
    let units: Units
    let change: ((PlannedSet) -> Void) -> Void

    @Environment(\.effortDisplay) private var effort

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s2) {
            if let number {
                Text(PlanCopy.setNumber(number))
                    .bedrockType(.caption)
                    .foregroundStyle(Colors.textMuted)
            }
            switch tracking {
            case .weightReps:
                intStepper(PlanCopy.reps, value: set.targetReps ?? 8, range: 1...30) { $0.targetReps = $1 }
                weightField
                rpeStepper
            case .reps:
                intStepper(PlanCopy.reps, value: set.targetReps ?? 10, range: 1...100) { $0.targetReps = $1 }
                rpeStepper
            case .time:
                intStepper(PlanCopy.seconds, value: Int(set.targetSeconds ?? 30), range: 5...600, step: 5) {
                    $0.targetSeconds = Double($1)
                }
            case .distanceTime:
                intStepper(PlanCopy.meters, value: Int(set.targetMeters ?? 20), range: 5...10_000, step: 5) {
                    $0.targetMeters = Double($1)
                }
            case .intervals:
                intStepper(PlanCopy.rounds, value: set.rounds ?? 8, range: 1...30) { $0.rounds = $1 }
                intStepper(PlanCopy.seconds, value: Int(set.targetSeconds ?? 20), range: 5...300, step: 5) {
                    $0.targetSeconds = Double($1)
                }
            }
            intStepper(PlanCopy.rest, value: Int(set.restSeconds ?? 60), range: 0...600, step: 15) {
                $0.restSeconds = Double($1)
            }
        }
    }

    private var weightField: some View {
        LabeledContent {
            TextField(
                value: Binding(
                    get: { set.targetLoadKg.map { (units.displayWeight(kg: $0) * 2).rounded() / 2 } },
                    set: { value in change { $0.targetLoadKg = value.map(units.kilograms(fromDisplay:)) } }),
                format: .number.precision(.fractionLength(0...1))
            ) {
                Text(PlanCopy.load)
            }
            // The row already has its label; the Mac would draw the field's as well.
            .labelsHidden()
            .multilineTextAlignment(.trailing)
            .bedrockType(.title3.numeric)
            .foregroundStyle(Colors.text)
            #if os(iOS)
                .keyboardType(.decimalPad)
            #endif
            Text(verbatim: units.weightSymbol)
                .bedrockType(.body)
                .foregroundStyle(Colors.text)
                .accessibilityHidden(true)
        } label: {
            Text(PlanCopy.load)
                .bedrockType(.body)
                .foregroundStyle(Colors.text)
        }
    }

    @ViewBuilder private var rpeStepper: some View {
        if effort.showsRPE, let rpe = set.targetRPE {
            Stepper(
                value: Binding(get: { rpe }, set: { value in change { $0.targetRPE = value } }), in: 5...10, step: 0.5
            ) {
                LabeledContent {
                    Text(rpe, format: .number.precision(.fractionLength(0...1)))
                        .bedrockType(.title3.numeric)
                        .foregroundStyle(Colors.text)
                } label: {
                    Text(PlanCopy.rpe)
                        .bedrockType(.body)
                        .foregroundStyle(Colors.text)
                }
            }
        }
    }

    private func intStepper(
        _ label: LocalizedStringResource, value: Int, range: ClosedRange<Int>, step: Int = 1,
        apply: @escaping (PlannedSet, Int) -> Void
    ) -> some View {
        Stepper(
            value: Binding(get: { value }, set: { new in change { apply($0, new) } }), in: range, step: step
        ) {
            LabeledContent {
                Text(value, format: .number)
                    .bedrockType(.title3.numeric)
                    .foregroundStyle(Colors.text)
            } label: {
                Text(label)
                    .bedrockType(.body)
                    .foregroundStyle(Colors.text)
            }
        }
    }
}

struct SwapSheet: View {
    let planned: PlannedExercise
    let equipment: Set<Equipment>
    @Environment(\.dismiss) private var dismiss
    @State private var searchesEverything = false
    let library = ExerciseLibrary.bundled

    var body: some View {
        NavigationStack {
            Group {
                if searchesEverything {
                    ExercisePicker(initialQuery: ExerciseQuery(availableEquipment: equipment.union([.bodyweight]))) {
                        pick($0)
                    }
                } else {
                    BrandList {
                        Section {
                            ForEach(
                                PlanEditor.alternatives(
                                    to: planned.exerciseID, equipment: equipment.union([.bodyweight]))
                            ) { alternative in
                                Button {
                                    pick(alternative.exercise)
                                } label: {
                                    AlternativeRow(alternative: alternative)
                                }
                                .buttonStyle(.plain)
                            }
                        } header: {
                            Text(PlanCopy.similar)
                                .bedrockType(.caption)
                                .foregroundStyle(Colors.textMuted)
                        }
                        Button {
                            searchesEverything = true
                        } label: {
                            Label {
                                Text(PlanCopy.searchAll)
                                    .bedrockType(.body)
                            } icon: {
                                Image(systemName: "magnifyingglass")
                            }
                        }
                    }
                }
            }
            .navigationTitle(
                Text(PlanCopy.swapTitle(library.exercise(id: planned.exerciseID)?.name ?? planned.exerciseID))
            )
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button {
                        dismiss()
                    } label: {
                        Text(ProfileCopy.cancel)
                    }
                }
            }
        }
    }

    private func pick(_ exercise: LibraryExercise) {
        PlanEditor.swap(planned, for: exercise)
        dismiss()
    }
}

/// A swap suggestion, tagged "Easier" or "Harder" in words and an icon when the library links it
/// to the exercise being swapped. VoiceOver reads the tag after the exercise's name.
private struct AlternativeRow: View {
    let alternative: PlanEditor.Alternative

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s1) {
            ExerciseRow(exercise: alternative.exercise)
            if let relation = alternative.relation {
                Label {
                    Text(relation.label)
                } icon: {
                    Image(systemName: relation.systemImage)
                }
                // A list row tints a label's icon and moves it into the row's gutter.
                .labelStyle(.titleAndIcon)
                .bedrockType(.caption)
                .foregroundStyle(Colors.textMuted)
                .padding(.bottom, Space.s1)
            }
        }
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }
}

extension PlanEditor.Alternative.Relation {
    fileprivate var label: LocalizedStringResource {
        switch self {
        case .easier: PlanCopy.swapEasier
        case .harder: PlanCopy.swapHarder
        }
    }

    fileprivate var systemImage: String {
        switch self {
        case .easier: "arrow.down.circle"
        case .harder: "arrow.up.circle"
        }
    }
}
