#if !os(watchOS)
    import SwiftData
    import SwiftUI
    import TransmuteCore

    public struct ProgressionSettingsView: View {
        @Bindable var profile: Profile
        @Environment(\.modelContext) private var context
        @Query private var customExercises: [CustomExercise]
        private let library: ExerciseLibrary

        public init(profile: Profile, library: ExerciseLibrary = .bundled) {
            self.profile = profile
            self.library = library
        }

        public var body: some View {
            BrandForm {
                Section {
                    incrementPicker(.upper, label: ProgressionCopy.upperBody)
                    incrementPicker(.lower, label: ProgressionCopy.lowerBody)
                } header: {
                    Text(ProgressionCopy.increments)
                        .bedrockType(.caption)
                        .foregroundStyle(Colors.textMuted)
                } footer: {
                    Text(ProgressionCopy.incrementsNote)
                        .bedrockType(.caption)
                        .foregroundStyle(Colors.textMuted)
                }
                Section {
                    if profile.progression.heldExerciseIDs.isEmpty {
                        Text(ProgressionCopy.noneHeld)
                            .bedrockType(.body)
                            .foregroundStyle(Colors.textMuted)
                    }
                    ForEach(profile.progression.heldExerciseIDs, id: \.self) { exerciseID in
                        heldRow(exerciseID)
                    }
                    .onDelete { offsets in
                        for exerciseID in offsets.map({ profile.progression.heldExerciseIDs[$0] }) {
                            release(exerciseID)
                        }
                    }
                } header: {
                    Text(ProgressionCopy.held)
                        .bedrockType(.caption)
                        .foregroundStyle(Colors.textMuted)
                } footer: {
                    Text(ProgressionCopy.heldNote)
                        .bedrockType(.caption)
                        .foregroundStyle(Colors.textMuted)
                }
            }
            .navigationTitle(Text(ProgressionCopy.title))
        }

        private var system: UnitSystem {
            Units(profile).weight
        }

        private func incrementPicker(_ region: BodyRegion, label: LocalizedStringResource) -> some View {
            Picker(selection: increment(region)) {
                ForEach(ProgressionSettings.incrementChoices(for: system), id: \.self) { value in
                    Text(verbatim: Units(all: system).formatIncrement(value))
                        .bedrockType(.title3.numeric)
                        .foregroundStyle(Colors.text)
                        .tag(value)
                }
            } label: {
                Text(label)
                    .bedrockType(.body)
                    .foregroundStyle(Colors.text)
            }
        }

        private func heldRow(_ exerciseID: String) -> some View {
            let name = name(of: exerciseID)
            return HStack {
                Text(verbatim: name)
                    .bedrockType(.body)
                    .foregroundStyle(Colors.text)
                Spacer()
                Button {
                    release(exerciseID)
                } label: {
                    Text(ProgressionCopy.letItProgress)
                        .bedrockType(.body)
                }
                .buttonStyle(.borderless)
                .frame(minHeight: 44)
                .accessibilityLabel(Text(ProgressionCopy.letNamedProgress(name)))
            }
        }

        private func increment(_ region: BodyRegion) -> Binding<Double> {
            Binding {
                profile.progression.increment(for: region, system: system)
            } set: { value in
                profile.progression.setIncrement(value, for: region, system: system)
                try? context.save()
            }
        }

        private func release(_ exerciseID: String) {
            profile.progression.setHeld(false, exerciseID)
            try? context.save()
        }

        private func name(of exerciseID: String) -> String {
            library.exercise(id: exerciseID)?.name
                ?? customExercises.first { $0.exerciseID == exerciseID }?.name
                ?? exerciseID
        }
    }

    #Preview {
        let fixture = SampleData.previewFixture()
        fixture.profile.progression.setHeld(true, "back-squat")
        return NavigationStack {
            ProgressionSettingsView(profile: fixture.profile)
        }
        .modelContainer(fixture.container)
        .bedrockRoot()
    }
#endif
