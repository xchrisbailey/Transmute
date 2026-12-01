import SwiftData
import SwiftUI
import TransmuteCore
import TransmuteUI

struct LogTableRow: Identifiable {
    let workout: Workout
    let date: Date
    let title: String
    let duration: TimeInterval
    let sets: Int
    let volumeKg: Double
    let records: Int

    var id: PersistentIdentifier { workout.persistentModelID }

    init(_ workout: Workout, records: Int) {
        let summary = WorkoutSummary(workout)
        self.workout = workout
        date = workout.startedAt
        title = workout.title
        duration = summary.duration
        sets = summary.sets
        volumeKg = summary.volumeKg
        self.records = records
    }

    static func rows(_ workouts: [Workout], records: [PersonalRecord]) -> [LogTableRow] {
        var counts: [PersistentIdentifier: Int] = [:]
        for record in records {
            if let id = record.set?.exercise?.workout?.persistentModelID {
                counts[id, default: 0] += 1
            }
        }
        return workouts.map { LogTableRow($0, records: counts[$0.persistentModelID] ?? 0) }
    }
}

#if os(macOS)
    public struct LogTableView: View {
        let profile: Profile
        let plan: Plan?
        /// Focus for the search field, so a Find command can put the cursor there.
        let searchFocus: FocusState<Bool>.Binding?
        @Binding var consumingOpenRequest: WorkoutOpenRequest?

        @Environment(\.modelContext) private var context
        @Query(sort: \Workout.startedAt, order: .reverse) private var workouts: [Workout]
        @Query private var records: [PersonalRecord]
        @Query(sort: \CustomExercise.name) private var customExercises: [CustomExercise]
        @State private var filter = WorkoutLog.Filter()
        @State private var range: HistoryView.DateRange = .any
        @State private var sortOrder = [KeyPathComparator(\LogTableRow.date, order: .reverse)]
        @State private var selection: LogTableRow.ID?
        @SceneStorage("log.showsInspector") private var showsInspector = true
        @State private var deleting: Workout?
        @State private var healthKeepsCopy = false

        public init(
            profile: Profile, plan: Plan?, searchFocus: FocusState<Bool>.Binding? = nil,
            consumingOpenRequest: Binding<WorkoutOpenRequest?> = .constant(nil)
        ) {
            self.profile = profile
            self.plan = plan
            self.searchFocus = searchFocus
            _consumingOpenRequest = consumingOpenRequest
        }

        private var library: ExerciseLibrary {
            ExerciseLibrary.bundled.adding(customExercises.map(LibraryExercise.init))
        }

        private var units: Units {
            Units(profile)
        }

        private var rows: [LogTableRow] {
            var filter = filter
            filter.dates = range.interval()
            let matching = WorkoutLog.workouts(workouts, matching: filter, library: library)
            return LogTableRow.rows(matching, records: records).sorted(using: sortOrder)
        }

        public var body: some View {
            let rows = rows
            let selected = rows.first { $0.id == selection }?.workout
            Table(rows, selection: $selection, sortOrder: $sortOrder) {
                columns
            }
            .scrollContentBackground(.hidden)
            .background(Colors.bg)
            .contextMenu(forSelectionType: LogTableRow.ID.self) { ids in
                if let workout = rows.first(where: { ids.contains($0.id) })?.workout {
                    Button(role: .destructive) {
                        deleting = workout
                    } label: {
                        Text(HistoryCopy.delete)
                    }
                }
            } primaryAction: { _ in
                showsInspector = true
            }
            .onDeleteCommand {
                deleting = selected
            }
            .onKeyPress(.return) {
                showsInspector.toggle()
                return .handled
            }
            .overlay {
                if rows.isEmpty { emptyState }
            }
            .searchable(text: $filter.text, prompt: Text(HistoryCopy.search))
            .modifier(SearchFocus(focus: searchFocus))
            .navigationTitle(Text(HistoryCopy.title))
            .toolbar { toolbar }
            .inspector(isPresented: $showsInspector) {
                inspector(selected)
                    .inspectorColumnWidth(min: 280, ideal: 340, max: 520)
            }
            .confirmationDialog(
                Text(deleteQuestion), isPresented: isConfirmingDelete, titleVisibility: .visible, presenting: deleting
            ) { workout in
                Button(role: .destructive) {
                    delete(workout)
                } label: {
                    Text(HistoryCopy.delete)
                }
            }
            .alert(Text(HistoryCopy.healthDeleteFailed), isPresented: $healthKeepsCopy) {}
            .onChange(of: consumingOpenRequest, initial: true) { _, request in
                guard let request else { return }
                consumingOpenRequest = nil
                guard let workout = workouts.first(where: { $0.id == request.workoutID && $0.endedAt != nil })
                else { return }
                filter = WorkoutLog.Filter()
                range = .any
                selection = workout.persistentModelID
                showsInspector = true
            }
        }

        private var deleteQuestion: LocalizedStringResource {
            Copy.deleteWorkout(
                deleting?.title ?? "", date: (deleting?.startedAt ?? .now).formatted(.dateTime.month().day()))
        }

        private var isConfirmingDelete: Binding<Bool> {
            Binding {
                deleting != nil
            } set: { isShown in
                if !isShown { deleting = nil }
            }
        }

        @TableColumnBuilder<LogTableRow, KeyPathComparator<LogTableRow>>
        private var columns: some TableColumnContent<LogTableRow, KeyPathComparator<LogTableRow>> {
            TableColumn(Text(HistoryCopy.columnDate), value: \.date) { row in
                Text(row.date, format: .dateTime.weekday(.abbreviated).day().month(.abbreviated).year())
                    .bedrockType(.callout)
            }
            .width(min: 124, ideal: 146)
            TableColumn(Text(HistoryCopy.columnWorkout), value: \.title) { row in
                Text(verbatim: row.title)
                    .bedrockType(.callout)
            }
            .width(min: 120, ideal: 200)
            TableColumn(Text(HistoryCopy.columnDuration), value: \.duration) { row in
                Text(verbatim: Units.clock(seconds: row.duration))
                    .bedrockType(.code)
            }
            .width(min: 64, ideal: 72)
            TableColumn(Text(HistoryCopy.columnSets), value: \.sets) { row in
                Text(verbatim: row.sets.formatted())
                    .bedrockType(.code)
            }
            .width(min: 40, ideal: 48)
            TableColumn(Text(HistoryCopy.columnVolume), value: \.volumeKg) { row in
                Text(verbatim: row.volumeKg > 0 ? units.formatWeight(kg: row.volumeKg) : "–")
                    .bedrockType(.code)
            }
            .width(min: 84, ideal: 108)
            TableColumn(Text(HistoryCopy.columnRecords), value: \.records) { row in
                RecordsCell(records: row.records)
            }
            .width(min: 60, ideal: 68)
        }

        @ToolbarContentBuilder private var toolbar: some ToolbarContent {
            ToolbarItem {
                LogFilterMenu(filter: $filter, range: $range, plan: plan)
            }
            ToolbarItem {
                Button {
                    showsInspector.toggle()
                } label: {
                    Label {
                        Text(HistoryCopy.details)
                    } icon: {
                        Image(systemName: "sidebar.trailing")
                    }
                }
            }
        }

        @ViewBuilder private var emptyState: some View {
            if workouts.contains(where: { $0.endedAt != nil }) {
                ContentUnavailableView {
                    Text(HistoryCopy.noMatches)
                        .bedrockType(.title2)
                        .foregroundStyle(Colors.text)
                } actions: {
                    Button {
                        filter = WorkoutLog.Filter()
                        range = .any
                    } label: {
                        Text(HistoryCopy.clearFilters)
                            .bedrockType(.body)
                    }
                }
            } else {
                ContentUnavailableView {
                    Image(systemName: "flask")
                        .foregroundStyle(Colors.primary)
                } description: {
                    Text(Copy.emptyLog)
                        .bedrockType(.body)
                        .foregroundStyle(Colors.textMuted)
                }
            }
        }

        @ViewBuilder private func inspector(_ workout: Workout?) -> some View {
            if let workout {
                NavigationStack {
                    WorkoutDetailView(workout: workout, profile: profile) { deleting = workout }
                }
                .id(workout.persistentModelID)
            } else {
                ContentUnavailableView {
                    Image(systemName: "list.bullet.rectangle")
                        .foregroundStyle(Colors.textMuted)
                } description: {
                    Text(HistoryCopy.noSelection)
                        .bedrockType(.body)
                        .foregroundStyle(Colors.textMuted)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Colors.bg)
            }
        }

        /// Deletes through `WorkoutLog`, which rebuilds the records. The Mac has no Health, so a
        /// workout that was saved there from the iPhone is left for the person to remove.
        private func delete(_ workout: Workout) {
            // The inspector lets go of the workout before it's gone.
            if selection == workout.persistentModelID { selection = nil }
            deleting = nil
            let healthID = try? WorkoutLog.delete(workout, in: context, library: library)
            healthKeepsCopy = healthID != nil
        }
    }

    /// A medal and a count when the workout set records, so gold isn't told by colour alone.
    private struct RecordsCell: View {
        let records: Int

        var body: some View {
            Group {
                if records > 0 {
                    HStack(spacing: Space.s1) {
                        Image(systemName: "medal.fill")
                            .foregroundStyle(Colors.reward)
                        Text(verbatim: records.formatted())
                            .bedrockType(.code)
                    }
                } else {
                    Text(verbatim: "–")
                        .bedrockType(.code)
                        .foregroundStyle(Colors.textMuted)
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(records > 0 ? HistoryCopy.recordsCount(records) : HistoryCopy.noRecords))
        }
    }

    private struct SearchFocus: ViewModifier {
        let focus: FocusState<Bool>.Binding?

        func body(content: Content) -> some View {
            if let focus {
                content.searchFocused(focus)
            } else {
                content
            }
        }
    }

    #Preview {
        let fixture = SampleData.previewFixture()
        return NavigationStack {
            LogTableView(profile: fixture.profile, plan: nil)
        }
        .modelContainer(fixture.container)
    }
#endif
