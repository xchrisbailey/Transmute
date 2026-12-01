#if !os(watchOS)
    import SwiftUI
    import TransmuteCore

    struct BodySection: View {
        @Binding var draft: ProfileDraft
        let units: Units
        var unitSystem: Binding<UnitSystem>?

        var body: some View {
            Section {
                if let unitSystem {
                    Picker(selection: unitSystem) {
                        ForEach(UnitSystem.allCases, id: \.self) { system in
                            Text(system.label).tag(system)
                        }
                    } label: {
                        Text(ProfileCopy.units)
                            .bedrockType(.body)
                            .foregroundStyle(Colors.text)
                    }
                    .pickerStyle(.segmented)
                }
                HeightField(cm: $draft.heightCm, system: units.height)
                WeightField(label: ProfileCopy.weight, kg: $draft.weightKg, units: units)
                LabeledContent {
                    TextField(value: $draft.birthYear, format: .number.grouping(.never)) {
                        Text(ProfileCopy.birthYear)
                            .foregroundStyle(Colors.textSubtle)
                    }
                    .numericEntry()
                    .multilineTextAlignment(.trailing)
                    .bedrockType(.title3.numeric)
                    .foregroundStyle(Colors.text)
                } label: {
                    Text(ProfileCopy.birthYear)
                        .bedrockType(.body)
                        .foregroundStyle(Colors.text)
                }
                Picker(selection: $draft.sex) {
                    Text(ProfileCopy.preferNotToSay).tag(Sex?.none)
                    ForEach(Sex.allCases, id: \.self) { sex in
                        Text(sex.label).tag(Sex?.some(sex))
                    }
                } label: {
                    Text(ProfileCopy.sex)
                        .bedrockType(.body)
                        .foregroundStyle(Colors.text)
                    Text(ProfileCopy.sexNote)
                        .bedrockType(.callout)
                        .foregroundStyle(Colors.textMuted)
                }
            } footer: {
                VStack(alignment: .leading, spacing: Space.s1) {
                    ForEach(draft.bodyIssues.filter(\.isShown), id: \.self) { issue in
                        Label {
                            Text(issue.message)
                                .foregroundStyle(Colors.dangerText)
                        } icon: {
                            Image(systemName: "exclamationmark.circle")
                                .foregroundStyle(Colors.danger)
                        }
                        .bedrockType(.caption)
                    }
                }
            }
        }
    }

    extension ProfileDraft.Issue {
        /// Missing values just keep Continue disabled; only wrong ones get a message.
        var isShown: Bool {
            self != .heightMissing && self != .weightMissing
        }

        var message: LocalizedStringResource {
            switch self {
            case .heightMissing, .heightOutOfRange: ProfileCopy.checkHeight
            case .weightMissing, .weightOutOfRange: ProfileCopy.checkWeight
            case .birthYearOutOfRange: ProfileCopy.checkBirthYear
            case .daysOutOfRange, .weekdaysDontMatchDays: ProfileCopy.pickDays(0)
            }
        }
    }

    struct ExperienceSection: View {
        @Binding var draft: ProfileDraft
        let units: Units

        static let mainLifts = ["back-squat", "bench-press", "deadlift", "overhead-press"]

        var body: some View {
            Section {
                ForEach(ExperienceLevel.allCases, id: \.self) { level in
                    Button {
                        draft.experience = level
                    } label: {
                        HStack(alignment: .firstTextBaseline) {
                            VStack(alignment: .leading, spacing: Space.s1) {
                                Text(level.label)
                                    .bedrockType(.title3)
                                    .foregroundStyle(Colors.text)
                                Text(level.detail)
                                    .bedrockType(.body)
                                    .foregroundStyle(Colors.textMuted)
                            }
                            Spacer()
                            Image(systemName: draft.experience == level ? "checkmark.circle.fill" : "circle")
                                .foregroundStyle(draft.experience == level ? Colors.primary : Colors.borderStrong)
                                .accessibilityHidden(true)
                        }
                        .contentShape(.rect)
                    }
                    .buttonStyle(.plain)
                    .accessibilityElement(children: .combine)
                    .accessibilityAddTraits(draft.experience == level ? [.isSelected, .isButton] : .isButton)
                }
            }
            if draft.experience == .advanced {
                Section {
                    ForEach(Self.mainLifts, id: \.self) { id in
                        KnownLiftRow(exerciseID: id, lifts: $draft.knownLifts, units: units)
                    }
                } header: {
                    Text(ProfileCopy.knownLiftsTitle)
                        .bedrockType(.caption)
                        .foregroundStyle(Colors.textMuted)
                } footer: {
                    Text(ProfileCopy.knownLiftsNote)
                        .bedrockType(.caption)
                        .foregroundStyle(Colors.textMuted)
                }
            }
        }
    }

    /// Weight × reps for one main lift. Empty means not entered.
    struct KnownLiftRow: View {
        let exerciseID: String
        @Binding var lifts: [KnownLift]
        let units: Units

        var body: some View {
            let name = ExerciseLibrary.bundled.exercise(id: exerciseID)?.name ?? exerciseID
            VStack(alignment: .leading) {
                Text(verbatim: name)
                    .bedrockType(.caption)
                    .foregroundStyle(Colors.text)
                HStack {
                    WeightField(label: ProfileCopy.weight, kg: weight, units: units)
                    TextField(value: reps, format: .number) {
                        Text(ProfileCopy.reps)
                            .foregroundStyle(Colors.textSubtle)
                    }
                    .numericEntry()
                    .multilineTextAlignment(.trailing)
                    .bedrockType(.title3.numeric)
                    .foregroundStyle(Colors.text)
                    .frame(maxWidth: 60)
                    .accessibilityLabel(Text(ProfileCopy.reps))
                    Text(verbatim: "×")
                        .bedrockType(.body)
                        .foregroundStyle(Colors.text)
                        .accessibilityHidden(true)
                }
            }
            .accessibilityElement(children: .contain)
            .accessibilityLabel(Text(verbatim: name))
        }

        private var index: Int? {
            lifts.firstIndex { $0.exerciseID == exerciseID }
        }

        private var weight: Binding<Double?> {
            Binding {
                index.map { lifts[$0].weightKg }
            } set: { value in
                if let value {
                    if let index {
                        lifts[index].weightKg = value
                    } else {
                        lifts.append(KnownLift(exerciseID: exerciseID, weightKg: value, reps: 1))
                    }
                } else if let index {
                    lifts.remove(at: index)
                }
            }
        }

        private var reps: Binding<Int?> {
            Binding {
                index.map { lifts[$0].reps }
            } set: { value in
                if let index { lifts[index].reps = max(1, min(value ?? 1, 30)) }
            }
        }
    }

    struct GoalSection: View {
        @Binding var draft: ProfileDraft

        var body: some View {
            Section {
                TextField(text: $draft.goalText, axis: .vertical) {
                    Text(ProfileCopy.goalPrompt)
                        .foregroundStyle(Colors.textSubtle)
                }
                .lineLimit(2...5)
                .bedrockType(.body)
                .foregroundStyle(Colors.text)
            }
            Section {
                ChipFlow(items: GoalChoice.allCases) { choice in
                    Chip(label: choice.label, isOn: tag(choice.tag))
                }
                .padding(.vertical, Space.s1)
            } header: {
                Text(ProfileCopy.goalChips)
                    .bedrockType(.caption)
                    .foregroundStyle(Colors.textMuted)
            }
        }

        private func tag(_ tag: GoalTag) -> Binding<Bool> {
            Binding {
                draft.goalTags.contains(tag)
            } set: { isOn in
                draft.goalTags.removeAll { $0 == tag }
                if isOn { draft.goalTags.append(tag) }
            }
        }
    }

    struct SportSection: View {
        @Binding var draft: ProfileDraft

        var body: some View {
            Section {
                TextField(text: $draft.sport, axis: .vertical) {
                    Text(ProfileCopy.sportPrompt)
                        .foregroundStyle(Colors.textSubtle)
                }
                .lineLimit(1...3)
                .bedrockType(.body)
                .foregroundStyle(Colors.text)
            } footer: {
                Text(ProfileCopy.sportNote)
                    .bedrockType(.caption)
                    .foregroundStyle(Colors.textMuted)
            }
            .onAppear {
                if draft.sport.isEmpty, let sport = ProfileDraft.mentionedSport(in: draft.goalText), sport != "court" {
                    draft.sport = sport
                }
            }
        }
    }
#endif
