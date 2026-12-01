import SwiftData
import SwiftUI
import TransmuteCore
import TransmuteUI

struct FinishView: View {
    let workout: Workout
    let summary: WorkoutSummary
    let units: Units
    let onSave: () -> Void

    @Environment(\.health) private var health
    @Environment(\.sessionLink) private var link
    @Query private var records: [PersonalRecord]
    @State private var healthStatus: HealthStatus = .idle

    enum HealthStatus {
        case idle, saving, saved, failed
    }

    var body: some View {
        BrandList {
            Section {
                Text(headline)
                    .bedrockType(.title1)
                    .foregroundStyle(Colors.text)
                    .accessibilityAddTraits(.isHeader)
                    .listRowBackground(Color.clear)
            }
            Section {
                figure(LogCopy.sets, "\(summary.sets)")
                if summary.volumeKg > 0 {
                    figure(LogCopy.volume, units.formatWeight(kg: summary.volumeKg))
                }
                figure(LogCopy.duration, Units.clock(seconds: summary.duration))
            }
            if !gold.isEmpty {
                Section {
                    ForEach(gold, id: \.first?.persistentModelID) { group in
                        if let record = group.first {
                            GoldRow(record: record, units: units)
                        }
                    }
                } header: {
                    Text(LogCopy.turnedToGold)
                        .bedrockType(.caption)
                        .foregroundStyle(Colors.textMuted)
                }
            }
            switch healthStatus {
            case .saved:
                Label {
                    Text(LogCopy.savedToHealth)
                } icon: {
                    Image(systemName: "heart.fill")
                }
                .bedrockType(.body)
                .foregroundStyle(Colors.textMuted)
            case .failed:
                Text(LogCopy.healthFailed)
                    .bedrockType(.body)
                    .foregroundStyle(Colors.dangerText)
            case .idle, .saving:
                EmptyView()
            }
        }
        .navigationBarBackButtonHidden()
        .safeAreaBar(edge: .bottom) {
            Button {
                Task { await save() }
            } label: {
                Text(LogCopy.save)
                    .bedrockType(.title3)
                    .foregroundStyle(
                        healthStatus == .saving ? AnyShapeStyle(.secondary) : AnyShapeStyle(Colors.onPrimary)
                    )
                    .frame(maxWidth: .infinity, minHeight: 52)
            }
            .buttonStyle(.glassProminent)
            .disabled(healthStatus == .saving)
            .padding(Space.s4)
        }
    }

    private var gold: [[PersonalRecord]] {
        let mine = records.filter { $0.set?.exercise?.workout === workout }
        return RecordBoard.gold(mine, since: workout.startedAt)
    }

    private var headline: LocalizedStringResource {
        summary.volumeKg > 0
            ? Copy.workDone(sets: summary.sets, moved: units.formatWeight(kg: summary.volumeKg))
            : LogCopy.workDone(sets: summary.sets)
    }

    private func figure(_ label: LocalizedStringResource, _ value: String) -> some View {
        LabeledContent {
            Text(verbatim: value)
                .bedrockType(.title2.numeric)
                .foregroundStyle(Colors.text)
        } label: {
            Text(label)
                .bedrockType(.body)
                .foregroundStyle(Colors.text)
        }
    }

    /// Writes the workout to Health once, then closes. A failure is shown but doesn't block.
    private func save() async {
        guard healthStatus != .saving else { return }
        guard let link, health.isAvailable, workout.healthKitWorkoutID == nil, healthStatus != .failed else {
            onSave()
            return
        }
        healthStatus = .saving
        do {
            try await link.saveToHealth(workout, with: health)
            healthStatus = workout.healthKitWorkoutID == nil ? .idle : .saved
            onSave()
        } catch {
            healthStatus = .failed
        }
    }
}

private struct GoldRow: View {
    let record: PersonalRecord
    let units: Units

    var body: some View {
        let name = ExerciseLibrary.bundled.exercise(id: record.exerciseID)?.name ?? record.exerciseID
        LabeledContent {
            Text(verbatim: RecordFormat.value(record.mark, units: units))
                .bedrockType(.title3.numeric)
                .foregroundStyle(Colors.rewardText)
        } label: {
            Label {
                Text(verbatim: "\(name) · \(String(localized: RecordFormat.label(record.mark, units: units)))")
                    .bedrockType(.body)
                    .foregroundStyle(Colors.text)
            } icon: {
                Image(systemName: "medal.fill")
                    .foregroundStyle(Colors.reward)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(RecordFormat.gold(record.mark, exercise: name, units: units)))
    }
}
