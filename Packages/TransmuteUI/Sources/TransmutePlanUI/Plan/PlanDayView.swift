import SwiftData
import SwiftUI
import TransmuteCore
import TransmuteIntelligence
import TransmuteUI

struct PlanDayView: View {
    @Bindable var day: PlanDay
    let plan: Plan
    let profile: Profile
    let service: any IntelligenceService

    @Environment(\.modelContext) private var context
    @State private var showsPicker = false
    @State private var showsRework = false
    @State private var showsGlossary = false
    let library = ExerciseLibrary.bundled

    private var units: Units {
        Units(profile)
    }

    var body: some View {
        BrandList {
            Section {
                VStack(alignment: .leading, spacing: Space.s2) {
                    Text(verbatim: day.focus)
                        .bedrockType(.title1)
                        .foregroundStyle(Colors.text)
                        .accessibilityAddTraits(.isHeader)
                    Text(PlanCalendar(plan: plan).date(of: day), format: .dateTime.weekday(.wide).day().month())
                        .bedrockType(.caption)
                        .foregroundStyle(Colors.textMuted)
                    if !day.notes.isEmpty {
                        Text(verbatim: "\(String(localized: PlanCopy.cuesFromLibrary)): \(day.notes)")
                            .bedrockType(.body)
                            .foregroundStyle(Colors.text)
                    }
                    Text(BrewCopy.minutes(day.estimatedMinutes))
                        .bedrockType(.caption)
                        .foregroundStyle(Colors.textMuted)
                }
                Picker(selection: weekday) {
                    ForEach(1...7, id: \.self) { weekday in
                        Text(verbatim: TrainingBrief.weekdayName(weekday)).tag(weekday)
                    }
                } label: {
                    Text(PlanCopy.moveDay)
                        .bedrockType(.body)
                        .foregroundStyle(Colors.text)
                }
            }
            Section {
                if day.orderedExercises.isEmpty {
                    Text(PlanCopy.emptyDay)
                        .bedrockType(.body)
                        .foregroundStyle(Colors.textMuted)
                }
                ForEach(day.orderedExercises) { planned in
                    NavigationLink {
                        PlannedExerciseView(planned: planned, equipment: Set(profile.equipment), units: units)
                    } label: {
                        PlannedExerciseRow(planned: planned, units: units, library: library)
                    }
                }
                .onMove { source, destination in
                    PlanEditor.move(in: day, from: source, to: destination)
                }
                .onDelete { offsets in
                    let ordered = day.orderedExercises
                    for index in offsets.sorted(by: >) {
                        PlanEditor.remove(ordered[index], from: day, in: context)
                    }
                }
                Button {
                    showsPicker = true
                } label: {
                    Label {
                        Text(PlanCopy.addExercise)
                            .bedrockType(.body)
                    } icon: {
                        Image(systemName: "plus")
                    }
                }
            } header: {
                Text(PlanCopy.session)
                    .bedrockType(.caption)
                    .foregroundStyle(Colors.textMuted)
            } footer: {
                Button {
                    showsGlossary = true
                } label: {
                    Text(PlanCopy.whatsThis)
                        .bedrockType(.caption)
                }
                .buttonStyle(.borderless)
            }
            Section {
                Button {
                    showsRework = true
                } label: {
                    Label {
                        Text(Copy.reworkDay)
                            .bedrockType(.body)
                    } icon: {
                        Image(systemName: "sparkles")
                    }
                    // A list row tints a label's icon, here primary on a primary button, where it
                    // vanishes and leaves the title looking off centre.
                    .labelStyle(.titleAndIcon)
                    .foregroundStyle(Colors.onPrimary)
                    .frame(maxWidth: .infinity, minHeight: 44)
                }
                .buttonStyle(.borderedProminent)
                .listRowBackground(Color.clear)
            }
        }
        .navigationTitle(Text(verbatim: day.focus))
        #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
        #endif
        .toolbar {
            UndoButtons()
            #if os(iOS)
                ToolbarItem {
                    EditButton()
                }
            #endif
        }
        .sheet(isPresented: $showsPicker) {
            NavigationStack {
                ExercisePicker(
                    initialQuery: ExerciseQuery(availableEquipment: Set(profile.equipment).union([.bodyweight]))
                ) { exercise in
                    PlanEditor.add(exercise, to: day)
                    showsPicker = false
                }
                .navigationTitle(Text(PlanCopy.addExercise))
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button {
                            showsPicker = false
                        } label: {
                            Text(ProfileCopy.cancel)
                        }
                    }
                }
            }
        }
        .sheet(isPresented: $showsRework) {
            ReworkDaySheet(day: day, plan: plan, profile: profile, service: service)
        }
        .sheet(isPresented: $showsGlossary) {
            GlossaryView()
        }
    }

    private var weekday: Binding<Weekday> {
        Binding {
            day.weekday
        } set: {
            PlanEditor.move(day, to: $0)
        }
    }
}

struct PlannedExerciseRow: View {
    let planned: PlannedExercise
    let units: Units
    let library: ExerciseLibrary

    @Environment(\.effortDisplay) private var effort

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s1) {
            HStack {
                if let group = planned.supersetGroup {
                    Label {
                        Text(PlanCopy.superset)
                    } icon: {
                        Image(systemName: "link")
                    }
                    .bedrockType(.caption)
                    .foregroundStyle(Colors.primaryText)
                    .accessibilityValue(Text(verbatim: "\(group)"))
                }
            }
            Text(verbatim: library.exercise(id: planned.exerciseID)?.name ?? planned.exerciseID)
                .bedrockType(.title3)
                .foregroundStyle(Colors.text)
            Text(verbatim: SetTargets(planned.orderedSets).summary(units: units, showing: effort))
                .bedrockType(.callout.numeric)
                .foregroundStyle(Colors.textMuted)
            if !planned.notes.isEmpty {
                Text(verbatim: planned.notes)
                    .bedrockType(.callout)
                    .foregroundStyle(Colors.textMuted)
            }
        }
        .accessibilityElement(children: .combine)
    }
}

struct GlossaryView: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            BrandList {
                term(PlanCopy.rpeTerm, PlanCopy.rpeHelp)
                term(PlanCopy.oneRepMaxTerm, PlanCopy.oneRepMaxHelp)
                term(PlanCopy.superset, PlanCopy.supersetHelp)
                term(PlanCopy.deloadTerm, PlanCopy.deloadHelp)
            }
            .navigationTitle(Text(PlanCopy.whatsThis))
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button {
                        dismiss()
                    } label: {
                        Text(PlanCopy.done)
                    }
                }
            }
        }
    }

    private func term(_ name: LocalizedStringResource, _ help: LocalizedStringResource) -> some View {
        VStack(alignment: .leading, spacing: Space.s1) {
            Text(name)
                .bedrockType(.title3)
                .foregroundStyle(Colors.text)
            Text(help)
                .bedrockType(.body)
                .foregroundStyle(Colors.textMuted)
        }
        .accessibilityElement(children: .combine)
    }
}
