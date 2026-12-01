#if !os(watchOS)
    import SwiftUI
    import TransmuteCore

    struct ScheduleSection: View {
        @Binding var draft: ProfileDraft

        var body: some View {
            Section {
                Stepper(value: $draft.schedule.daysPerWeek, in: ProfileDraft.daysRange) {
                    Text(ProfileCopy.daysPerWeek(draft.schedule.daysPerWeek))
                        .bedrockType(.body)
                        .foregroundStyle(Colors.text)
                }
                .onChange(of: draft.schedule.daysPerWeek) { _, days in
                    draft.schedule.preferredWeekdays = ProfileDraft.suggestedWeekdays(
                        days: days, commitments: draft.schedule.commitments)
                }
                VStack(alignment: .leading) {
                    Text(ProfileCopy.whichDays)
                        .bedrockType(.caption)
                        .foregroundStyle(Colors.text)
                    ChipFlow(items: Array(1...7)) { weekday in
                        Chip(
                            label: LocalizedStringResource(stringLiteral: WeekdayNames.short(weekday)),
                            isOn: day(weekday)
                        )
                        .accessibilityLabel(Text(verbatim: WeekdayNames.full(weekday)))
                    }
                    if draft.scheduleIssues.contains(.weekdaysDontMatchDays) {
                        Text(ProfileCopy.pickDays(draft.schedule.daysPerWeek))
                            .bedrockType(.caption)
                            .foregroundStyle(Colors.dangerText)
                    }
                }
                Stepper(value: $draft.schedule.sessionMinutes, in: ProfileDraft.sessionRange, step: 15) {
                    Text(ProfileCopy.sessionLength(draft.schedule.sessionMinutes))
                        .bedrockType(.body)
                        .foregroundStyle(Colors.text)
                }
                Stepper(value: $draft.schedule.weeks, in: ProfileDraft.weeksRange) {
                    Text(ProfileCopy.planLength(draft.schedule.weeks))
                        .bedrockType(.body)
                        .foregroundStyle(Colors.text)
                }
            }
            if !draft.sport.isEmpty {
                Section {
                    ForEach($draft.schedule.commitments, id: \.self) { $commitment in
                        CommitmentRow(commitment: $commitment)
                    }
                    .onDelete { draft.schedule.commitments.remove(atOffsets: $0) }
                    Button {
                        let used = Set(draft.schedule.commitments.map(\.weekday))
                        let weekday = (1...7).reversed().first { !used.contains($0) } ?? 6
                        draft.schedule.commitments.append(
                            Commitment(
                                weekday: weekday, label: String(localized: ProfileCopy.defaultCommitment),
                                intensity: .hard))
                    } label: {
                        Label {
                            Text(ProfileCopy.addCommitment)
                                .bedrockType(.body)
                        } icon: {
                            Image(systemName: "plus")
                        }
                    }
                } header: {
                    Text(ProfileCopy.commitments)
                        .bedrockType(.caption)
                        .foregroundStyle(Colors.textMuted)
                } footer: {
                    Text(ProfileCopy.commitmentsNote)
                        .bedrockType(.caption)
                        .foregroundStyle(Colors.textMuted)
                }
            }
        }

        private func day(_ weekday: Weekday) -> Binding<Bool> {
            Binding {
                draft.schedule.preferredWeekdays.contains(weekday)
            } set: { isOn in
                draft.schedule.preferredWeekdays.removeAll { $0 == weekday }
                if isOn { draft.schedule.preferredWeekdays.append(weekday) }
                draft.schedule.preferredWeekdays.sort()
            }
        }
    }

    struct CommitmentRow: View {
        @Binding var commitment: Commitment

        var body: some View {
            VStack(alignment: .leading) {
                TextField(text: $commitment.label) {
                    Text(ProfileCopy.commitmentLabel)
                        .foregroundStyle(Colors.textSubtle)
                }
                .bedrockType(.body)
                .foregroundStyle(Colors.text)
                Picker(selection: $commitment.weekday) {
                    ForEach(1...7, id: \.self) { weekday in
                        Text(verbatim: WeekdayNames.full(weekday)).tag(weekday)
                    }
                } label: {
                    Text(ProfileCopy.day)
                        .bedrockType(.body)
                        .foregroundStyle(Colors.text)
                }
                Picker(selection: $commitment.intensity) {
                    ForEach(Commitment.Intensity.allCases, id: \.self) { intensity in
                        Text(intensity.label).tag(intensity)
                    }
                } label: {
                    Text(ProfileCopy.intensity)
                        .bedrockType(.body)
                        .foregroundStyle(Colors.text)
                }
                .pickerStyle(.segmented)
            }
        }
    }

    struct EquipmentSection: View {
        @Binding var draft: ProfileDraft
        let kit: Kit
        @State private var showsEverything = false

        var body: some View {
            Section {
                Picker(selection: preset) {
                    ForEach(EquipmentPreset.allCases, id: \.self) { preset in
                        Text(preset.label)
                            .bedrockType(.body)
                            .foregroundStyle(Colors.text)
                            .tag(EquipmentPreset?.some(preset))
                    }
                } label: {
                    EmptyView()
                }
                .pickerStyle(.inline)
                .labelsHidden()
                DisclosureGroup(isExpanded: $showsEverything) {
                    ForEach(Equipment.allCases.filter { $0 != .bodyweight }, id: \.self) { item in
                        Toggle(isOn: has(item)) {
                            Text(item.label)
                                .bedrockType(.body)
                                .foregroundStyle(Colors.text)
                        }
                    }
                } label: {
                    Text(ProfileCopy.everything)
                        .bedrockType(.body)
                        .foregroundStyle(Colors.text)
                }
            }
            switch kit {
            case .plateSetup(let plates):
                Section {
                    NavigationLink {
                        PlateSetupView(inventory: plates)
                    } label: {
                        Text(PlateCopy.setup)
                            .bedrockType(.body)
                            .foregroundStyle(Colors.text)
                    }
                } footer: {
                    Text(PlateCopy.setupNote)
                        .bedrockType(.caption)
                        .foregroundStyle(Colors.textMuted)
                }
            case .barWeight(let kg, let units):
                if draft.equipment.contains(.barbell) {
                    Section {
                        WeightField(label: ProfileCopy.barbellWeight, kg: kg, units: units)
                    }
                }
            }
        }

        enum Kit {
            case plateSetup(Binding<PlateInventory>)
            case barWeight(Binding<Double?>, Units)
        }

        private var preset: Binding<EquipmentPreset?> {
            Binding {
                EquipmentPreset.matching(draft.equipment)
            } set: { preset in
                if let preset { draft.equipment = preset.equipment }
            }
        }

        private func has(_ item: Equipment) -> Binding<Bool> {
            Binding {
                draft.equipment.contains(item)
            } set: { isOn in
                if isOn { draft.equipment.insert(item) } else { draft.equipment.remove(item) }
                draft.equipment.insert(.bodyweight)
            }
        }
    }

    struct LimitationsSection: View {
        @Binding var draft: ProfileDraft

        var body: some View {
            Section {
                TextField(text: $draft.limitations, axis: .vertical) {
                    Text(ProfileCopy.limitationsPrompt)
                        .foregroundStyle(Colors.textSubtle)
                }
                .lineLimit(2...5)
                .bedrockType(.body)
                .foregroundStyle(Colors.text)
            } footer: {
                Text(ProfileCopy.limitationsNote)
                    .bedrockType(.caption)
                    .foregroundStyle(Colors.textMuted)
            }
            Section {
                ChipFlow(items: BodyArea.allCases) { area in
                    Chip(label: area.label, isOn: binding(for: area))
                }
                .padding(.vertical, Space.s1)
            } header: {
                Text(ProfileCopy.areas)
                    .bedrockType(.caption)
                    .foregroundStyle(Colors.textMuted)
            }
        }

        private func binding(for area: BodyArea) -> Binding<Bool> {
            Binding {
                draft.limitationAreas.contains(area)
            } set: { isOn in
                if isOn { draft.limitationAreas.insert(area) } else { draft.limitationAreas.remove(area) }
            }
        }
    }
#endif
