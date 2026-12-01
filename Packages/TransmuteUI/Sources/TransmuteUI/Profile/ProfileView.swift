#if !os(watchOS)
    import SwiftData
    import SwiftUI
    import TransmuteCore

    public struct ProfileView: View {
        @Bindable var profile: Profile
        @Environment(\.modelContext) private var context
        @Environment(\.health) private var health
        @State private var draft: ProfileDraft
        @State private var newWeight: Double?

        public init(profile: Profile) {
            self.profile = profile
            _draft = State(initialValue: ProfileDraft(profile))
        }

        public var body: some View {
            BrandForm {
                BodySection(draft: $draft, units: units)
                ExperienceSection(draft: $draft, units: units)
                GoalSection(draft: $draft)
                if draft.suggestsSport || !draft.sport.isEmpty {
                    SportSection(draft: $draft)
                }
                ScheduleSection(draft: $draft)
                EquipmentSection(draft: $draft, kit: .plateSetup(plates))
                LimitationsSection(draft: $draft)
                Section {
                    NavigationLink {
                        ProgressionSettingsView(profile: profile)
                    } label: {
                        Text(ProgressionCopy.title)
                            .bedrockType(.body)
                            .foregroundStyle(Colors.text)
                    }
                }
                bodyweightHistory
            }
            .navigationTitle(Text(ProfileCopy.profile))
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button {
                        save()
                    } label: {
                        Text(ProfileCopy.save)
                    }
                    .disabled(!draft.isComplete || draft == ProfileDraft(profile))
                }
            }
        }

        private var units: Units {
            Units(profile)
        }

        private var plates: Binding<PlateInventory> {
            Binding {
                profile.plates
            } set: {
                profile.plates = $0
                try? context.save()
            }
        }

        private var bodyweightHistory: some View {
            Section {
                HStack {
                    WeightField(label: ProfileCopy.addWeight, kg: $newWeight, units: units)
                    Button {
                        Task { await addWeight() }
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .accessibilityLabel(Text(ProfileCopy.addWeight))
                    }
                    .buttonStyle(.borderless)
                    .disabled(newWeight.map { !ProfileDraft.weightRange.contains($0) } ?? true)
                }
                let entries = (profile.bodyweights ?? []).sorted { $0.date > $1.date }
                if entries.isEmpty {
                    Text(ProfileCopy.noWeights)
                        .bedrockType(.body)
                        .foregroundStyle(Colors.textMuted)
                }
                ForEach(entries) { entry in
                    LabeledContent {
                        Text(verbatim: units.formatWeight(kg: entry.kg))
                            .bedrockType(.title3.numeric)
                            .foregroundStyle(Colors.text)
                    } label: {
                        Text(entry.date, format: .dateTime.day().month().year())
                            .bedrockType(.body)
                            .foregroundStyle(Colors.text)
                        if entry.healthKitSampleID != nil {
                            Text(ProfileCopy.fromHealth)
                                .bedrockType(.callout)
                                .foregroundStyle(Colors.textMuted)
                        }
                    }
                    .swipeActions {
                        Button(role: .destructive) {
                            context.delete(entry)
                        } label: {
                            Text(ProfileCopy.deleteWeight)
                        }
                    }
                }
                if health.isAvailable {
                    Button {
                        Task { await importFromHealth() }
                    } label: {
                        Label {
                            Text(ProfileCopy.importFromHealth)
                                .bedrockType(.body)
                        } icon: {
                            Image(systemName: "heart.fill")
                        }
                    }
                }
            } header: {
                Text(ProfileCopy.bodyweight)
                    .bedrockType(.caption)
                    .foregroundStyle(Colors.textMuted)
            }
        }

        private func save() {
            draft.apply(to: profile)
            try? context.save()
            draft = ProfileDraft(profile)
        }

        /// Saves the weight here and, when allowed, to Health too. The Health sample's id is
        /// kept on the entry so importing never brings it back as a duplicate.
        private func addWeight() async {
            guard let kg = newWeight else { return }
            let entry = BodyweightEntry(kg: kg)
            profile.bodyweights?.append(entry)
            newWeight = nil
            draft.weightKg = kg
            if health.isAvailable {
                try? await health.requestAccess(.profile)
                entry.healthKitSampleID = try? await health.saveBodyweight(kg: kg, at: entry.date)
            }
            try? context.save()
        }

        private func importFromHealth() async {
            try? await health.requestAccess(.profile)
            let since = Calendar.current.date(byAdding: .year, value: -1, to: .now) ?? .distantPast
            HealthImport.merge(await health.bodyweights(since: since), into: profile)
            try? context.save()
        }
    }

    #Preview {
        let fixture = SampleData.previewFixture()
        return NavigationStack {
            ProfileView(profile: fixture.profile)
        }
        .modelContainer(fixture.container)
        .bedrockRoot()
    }
#endif
