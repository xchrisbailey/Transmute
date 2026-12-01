import SwiftData
import SwiftUI
import TransmuteCore
import TransmuteIntelligence
import TransmuteUI

struct PlanGridExerciseRow: View {
    let planned: PlannedExercise
    let day: PlanDay
    let plan: Plan
    let units: Units
    @Environment(\.effortDisplay) private var effort

    @State private var showsTargets = false
    @State private var isTargeted = false
    let library = ExerciseLibrary.bundled

    private var name: String {
        library.exercise(id: planned.exerciseID)?.name ?? planned.exerciseID
    }

    private var index: Int {
        day.orderedExercises.firstIndex { $0 === planned } ?? 0
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s0) {
            HStack(alignment: .firstTextBaseline, spacing: Space.s1) {
                Text(verbatim: name)
                    .bedrockType(.callout)
                    .foregroundStyle(Colors.text)
                    .fixedSize(horizontal: false, vertical: true)
                if planned.supersetGroup != nil {
                    Image(systemName: "link")
                        .bedrockType(.caption)
                        .foregroundStyle(Colors.primary)
                        .accessibilityLabel(Text(PlanCopy.superset))
                }
            }
            Text(verbatim: SetTargets(planned.orderedSets).summary(units: units, showing: effort))
                .bedrockType(.caption.numeric)
                .foregroundStyle(Colors.textMuted)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, Space.s1)
        .padding(.horizontal, Space.s2)
        .background(Colors.bgSubtle, in: .rect(cornerRadius: Radius.sm))
        .overlay {
            if isTargeted {
                RoundedRectangle(cornerRadius: Radius.sm)
                    .strokeBorder(Colors.primary, lineWidth: 2)
            }
        }
        .contentShape(.rect)
        .onTapGesture {
            showsTargets = true
        }
        .draggable(PlanGridItem(day: day, in: plan, exercise: planned)) {
            Text(verbatim: name)
                .bedrockType(.caption)
                .foregroundStyle(Colors.text)
                .padding(Space.s2)
                .cardSurface()
        }
        .dropDestination(for: PlanGridItem.self) { items, _ in
            items.first?.drop(in: plan, week: day.week, weekday: day.weekday, onto: planned) ?? false
        } isTargeted: {
            isTargeted = $0
        }
        .popover(isPresented: $showsTargets, arrowEdge: .trailing) {
            PlanGridTargetsEditor(planned: planned, name: name, units: units)
        }
        .contextMenu { actions }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
        .accessibilityAction {
            showsTargets = true
        }
        .accessibilityActions { actions }
    }

    @ViewBuilder private var actions: some View {
        Button {
            showsTargets = true
        } label: {
            Text(PlanGridCopy.editTargets)
        }
        Divider()
        Button {
            PlanEditor.move(planned, to: day, at: index - 1)
        } label: {
            Text(PlanGridCopy.moveUp)
        }
        .disabled(index == 0)
        Button {
            PlanEditor.move(planned, to: day, at: index + 1)
        } label: {
            Text(PlanGridCopy.moveDown)
        }
        .disabled(index >= day.orderedExercises.count - 1)
        Menu {
            ForEach(1...max(1, plan.weekCount), id: \.self) { week in
                let others = plan.orderedDays.filter { $0.week == week && $0 !== day }
                if !others.isEmpty {
                    Menu {
                        ForEach(others) { other in
                            Button {
                                PlanEditor.move(planned, to: other)
                            } label: {
                                Text(verbatim: "\(PlanGridCopy.weekdayName(other.weekday)) · \(other.focus)")
                            }
                        }
                    } label: {
                        Text(BrewCopy.week(week))
                    }
                }
            }
        } label: {
            Text(PlanGridCopy.moveToDay)
        }
    }
}

struct PlanGridTargetsEditor: View {
    let planned: PlannedExercise
    let name: String
    let units: Units

    @Environment(\.modelContext) private var context
    let library = ExerciseLibrary.bundled

    private var sets: Binding<Int> {
        Binding {
            planned.orderedSets.count
        } set: {
            PlanEditor.setSetCount(of: planned, to: $0, in: context)
        }
    }

    var body: some View {
        Form {
            Section {
                Stepper(value: sets, in: 1...12) {
                    LabeledContent {
                        Text(planned.orderedSets.count, format: .number)
                            .bedrockType(.title3.numeric)
                            .foregroundStyle(Colors.text)
                    } label: {
                        Text(PlanGridCopy.sets)
                            .bedrockType(.body)
                            .foregroundStyle(Colors.text)
                    }
                }
                if let first = planned.orderedSets.first {
                    SetTargetEditor(
                        number: nil, set: first,
                        tracking: library.exercise(id: planned.exerciseID)?.tracking ?? .weightReps, units: units
                    ) { change in
                        for target in planned.orderedSets {
                            change(target)
                        }
                        PlanEditor.touched(planned)
                    }
                }
            } header: {
                Text(verbatim: name)
                    .bedrockType(.title3)
                    .foregroundStyle(Colors.text)
            }
        }
        .formStyle(.grouped)
        .frame(minWidth: 320)
    }
}
