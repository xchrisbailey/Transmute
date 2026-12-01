import SwiftData
import SwiftUI
import TransmuteCore

///     RecordsView(since: plan.startDate, units: Units(profile))
public struct RecordsView: View {
    let since: Date?
    let units: Units
    let library: ExerciseLibrary

    @Query(sort: \PersonalRecord.date, order: .reverse) private var records: [PersonalRecord]
    @Query private var customExercises: [CustomExercise]

    /// - Parameter since: the start of "Turned to gold this block". `nil` leaves the section out.
    public init(since: Date?, units: Units, library: ExerciseLibrary = .bundled) {
        self.since = since
        self.units = units
        self.library = library
    }

    private func name(of exerciseID: String) -> String {
        library.exercise(id: exerciseID)?.name
            ?? customExercises.first { $0.exerciseID == exerciseID }?.name
            ?? exerciseID
    }

    public var body: some View {
        let bests = RecordBoard.bests(records)
        let exercises = bests.keys.sorted { name(of: $0).localizedStandardCompare(name(of: $1)) == .orderedAscending }
        BrandList {
            if let since, !records.isEmpty {
                Section {
                    let gold = RecordBoard.gold(records, since: since)
                    if gold.isEmpty {
                        Text(RecordCopy.noGoldThisBlock)
                            .bedrockType(.body)
                            .foregroundStyle(Colors.textMuted)
                    }
                    ForEach(gold, id: \.first?.persistentModelID) { group in
                        GoldRow(records: group, exercise: name(of: group.first?.exerciseID ?? ""), units: units)
                    }
                } header: {
                    Text(RecordCopy.goldThisBlock)
                        .bedrockType(.caption)
                        .foregroundStyle(Colors.textMuted)
                }
            }
            ForEach(exercises, id: \.self) { exerciseID in
                Section {
                    ForEach(bests[exerciseID] ?? []) { record in
                        BestRow(record: record, units: units)
                    }
                } header: {
                    Text(verbatim: name(of: exerciseID))
                        .bedrockType(.caption)
                        .foregroundStyle(Colors.textMuted)
                }
            }
        }
        .overlay {
            if records.isEmpty {
                ContentUnavailableView {
                    Label {
                        Text(RecordCopy.title)
                            .bedrockType(.title2)
                            .foregroundStyle(Colors.text)
                    } icon: {
                        Image(systemName: "medal")
                            .foregroundStyle(Colors.textMuted)
                    }
                } description: {
                    Text(RecordCopy.empty)
                        .bedrockType(.body)
                        .foregroundStyle(Colors.textMuted)
                }
            }
        }
        .navigationTitle(Text(RecordCopy.title))
    }
}

private struct GoldRow: View {
    let records: [PersonalRecord]
    let exercise: String
    let units: Units

    var body: some View {
        if let headline = records.first {
            HStack(alignment: .firstTextBaseline, spacing: Space.s3) {
                Image(systemName: "medal.fill")
                    .foregroundStyle(Colors.reward)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: Space.s1) {
                    Text(verbatim: exercise)
                        .bedrockType(.body)
                        .foregroundStyle(Colors.text)
                    HStack(alignment: .firstTextBaseline) {
                        Text(RecordFormat.label(headline.mark, units: units))
                            .bedrockType(.callout)
                            .foregroundStyle(Colors.text)
                        Text(verbatim: RecordFormat.value(headline.mark, units: units))
                            .bedrockType(.callout.numeric)
                            .foregroundStyle(Colors.rewardText)
                    }
                    if records.count > 1 {
                        let others = records.dropFirst().map {
                            String(localized: RecordFormat.label($0.mark, units: units))
                        }
                        Text(RecordCopy.also(others.formatted(.list(type: .and))))
                            .bedrockType(.callout)
                            .foregroundStyle(Colors.textMuted)
                    }
                }
                Spacer(minLength: 0)
                Text(headline.date, format: .dateTime.day().month())
                    .bedrockType(.caption)
                    .foregroundStyle(Colors.textMuted)
            }
            .frame(minHeight: 44)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(RecordFormat.gold(headline.mark, exercise: exercise, units: units)))
            .accessibilityValue(Text(headline.date, format: .dateTime.day().month()))
        }
    }
}

private struct BestRow: View {
    let record: PersonalRecord
    let units: Units

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(RecordFormat.label(record.mark, units: units))
                .bedrockType(.body)
                .foregroundStyle(Colors.text)
            Spacer()
            Text(verbatim: RecordFormat.value(record.mark, units: units))
                .bedrockType(.title3.numeric)
                .foregroundStyle(Colors.text)
            Text(record.date, format: .dateTime.day().month().year())
                .bedrockType(.caption)
                .foregroundStyle(Colors.textMuted)
        }
        .frame(minHeight: 44)
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    let container = SampleData.previewFixture().container
    try? RecordBook(context: container.mainContext).recomputeAll()
    return NavigationStack {
        RecordsView(since: .now.addingTimeInterval(-14 * 86_400), units: Units(all: .metric))
    }
    .modelContainer(container)
    .bedrockRoot()
}
