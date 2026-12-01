import SwiftData
import SwiftUI
import TransmuteCore
import TransmuteIntelligence
import TransmuteUI

public struct ReworkDaySheet: View {
    let day: PlanDay
    let plan: Plan
    let profile: Profile
    let service: any IntelligenceService

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @Environment(\.effortDisplay) private var effort
    @State private var note = ""
    @State private var result: TemplateDay?
    @State private var error: IntelligenceError?
    @State private var isWorking = false
    @State private var status: IntelligenceStatus
    let library = ExerciseLibrary.bundled

    public init(day: PlanDay, plan: Plan, profile: Profile, service: any IntelligenceService) {
        self.day = day
        self.plan = plan
        self.profile = profile
        self.service = service
        _status = State(initialValue: IntelligenceStatus(service: service))
    }

    private var units: Units {
        Units(profile)
    }

    private var canRework: Bool {
        !note.trimmingCharacters(in: .whitespaces).isEmpty && status.availability.canGenerate
    }

    public var body: some View {
        NavigationStack {
            BrandForm {
                Section {
                    TextField(text: $note, axis: .vertical) {
                        Text(PlanCopy.reworkPrompt)
                    }
                    .lineLimit(2...4)
                    .bedrockType(.body)
                    .foregroundStyle(Colors.text)
                    IntelligenceNotice(availability: status.availability)
                    if isWorking {
                        HStack {
                            ProgressView()
                            Text(PlanCopy.reworking)
                                .bedrockType(.body)
                                .foregroundStyle(Colors.primaryText)
                        }
                        .accessibilityElement(children: .combine)
                    } else if result == nil {
                        Button {
                            Task { await rework() }
                        } label: {
                            Text(PlanCopy.reworkGo)
                                .bedrockType(.body)
                                .foregroundStyle(
                                    canRework ? AnyShapeStyle(Colors.onPrimary) : AnyShapeStyle(.secondary)
                                )
                                .frame(maxWidth: .infinity, minHeight: 44)
                        }
                        .buttonStyle(.borderedProminent)
                        .disabled(!canRework)
                    }
                    if let error {
                        Text(error.message)
                            .bedrockType(.body)
                            .foregroundStyle(Colors.dangerText)
                    }
                }
                if let result {
                    diff(result)
                    Section {
                        Button {
                            result.replaceExercises(of: day, in: context)
                            dismiss()
                        } label: {
                            Text(PlanCopy.useThis)
                                .bedrockType(.body)
                                .foregroundStyle(Colors.onPrimary)
                                .frame(maxWidth: .infinity, minHeight: 44)
                        }
                        .buttonStyle(.borderedProminent)
                        Button {
                            self.result = nil
                        } label: {
                            Text(PlanCopy.keepOriginal)
                                .bedrockType(.body)
                                .frame(maxWidth: .infinity, minHeight: 44)
                        }
                    }
                }
            }
            .navigationTitle(Text(Copy.reworkDay))
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button {
                        dismiss()
                    } label: {
                        Text(ProfileCopy.cancel)
                    }
                }
            }
            .task { await status.watch() }
        }
    }

    private func diff(_ result: TemplateDay) -> some View {
        let before = day.orderedExercises.map(\.exerciseID)
        let after = result.exercises.map(\.exerciseID)
        return Group {
            Section {
                ForEach(Array(result.exercises.enumerated()), id: \.offset) { _, exercise in
                    let kept = before.contains(exercise.exerciseID)
                    DiffRow(
                        name: name(exercise.exerciseID),
                        detail: SetTargets(exercise.sets).summary(units: units, showing: effort),
                        marker: kept ? PlanCopy.kept : PlanCopy.added, icon: kept ? "equal" : "plus",
                        change: kept ? .kept : .added)
                }
            } header: {
                Text(PlanCopy.after)
                    .bedrockType(.caption)
                    .foregroundStyle(Colors.textMuted)
            } footer: {
                if !result.why.isEmpty {
                    Text(verbatim: result.why)
                        .bedrockType(.caption)
                        .foregroundStyle(Colors.textMuted)
                }
            }
            let removed = before.filter { !after.contains($0) }
            if !removed.isEmpty {
                Section {
                    ForEach(removed, id: \.self) { id in
                        DiffRow(
                            name: name(id), detail: nil, marker: PlanCopy.removed, icon: "minus", change: .removed)
                    }
                } header: {
                    Text(PlanCopy.before)
                        .bedrockType(.caption)
                        .foregroundStyle(Colors.textMuted)
                }
            }
        }
    }

    private func name(_ id: String) -> String {
        library.exercise(id: id)?.name ?? id
    }

    private func rework() async {
        isWorking = true
        error = nil
        defer { isWorking = false }
        do {
            result = try await PlanBrewer(service: service).rework(
                ReworkTarget(day, in: plan), note: note, brief: TrainingBrief(profile), units: units.weight)
        } catch let failure as IntelligenceError {
            error = failure
        } catch {
            self.error = .failed(detail: "\(error)")
        }
    }
}

struct DiffRow: View {
    enum Change {
        case kept, added, removed
    }

    let name: String
    let detail: String?
    let marker: LocalizedStringResource
    let icon: String
    let change: Change

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Image(systemName: icon)
                .foregroundStyle(iconColor)
                .accessibilityHidden(true)
            VStack(alignment: .leading) {
                Text(verbatim: name)
                    .bedrockType(.body)
                    .foregroundStyle(Colors.text)
                if let detail {
                    Text(verbatim: detail)
                        .bedrockType(.callout.numeric)
                        .foregroundStyle(Colors.textMuted)
                }
            }
            Spacer()
            Text(marker)
                .bedrockType(.caption)
                .foregroundStyle(markerColor)
        }
        .accessibilityElement(children: .combine)
    }

    private var iconColor: Color {
        switch change {
        case .kept: Colors.textMuted
        case .added: Colors.success
        case .removed: Colors.danger
        }
    }

    private var markerColor: Color {
        switch change {
        case .kept: Colors.textMuted
        case .added: Colors.successText
        case .removed: Colors.dangerText
        }
    }
}
