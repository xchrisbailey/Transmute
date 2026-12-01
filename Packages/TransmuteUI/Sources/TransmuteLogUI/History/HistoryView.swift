import SwiftData
import SwiftUI
import TransmuteCore
import TransmuteUI

public struct HistoryView: View {
    let profile: Profile
    let plan: Plan?

    @Query(sort: \Workout.startedAt, order: .reverse) private var workouts: [Workout]
    @Query private var records: [PersonalRecord]
    @Query(sort: \CustomExercise.name) private var customExercises: [CustomExercise]
    @State private var filter = WorkoutLog.Filter()
    @State private var range: DateRange = .any
    @Binding var consumingOpenRequest: WorkoutOpenRequest?
    @State private var opened: Workout?

    public init(
        profile: Profile, plan: Plan?, consumingOpenRequest: Binding<WorkoutOpenRequest?> = .constant(nil)
    ) {
        self.profile = profile
        self.plan = plan
        _consumingOpenRequest = consumingOpenRequest
    }

    enum DateRange: CaseIterable {
        case any, month, quarter, year

        var label: LocalizedStringResource {
            switch self {
            case .any: HistoryCopy.anyTime
            case .month: HistoryCopy.lastMonth
            case .quarter: HistoryCopy.lastQuarter
            case .year: HistoryCopy.lastYear
            }
        }

        func interval(now: Date = .now) -> DateInterval? {
            let days: Double? =
                switch self {
                case .any: nil
                case .month: 28
                case .quarter: 91
                case .year: 365
                }
            return days.map { DateInterval(start: now.addingTimeInterval(-$0 * 86_400), end: now) }
        }
    }

    private var library: ExerciseLibrary {
        ExerciseLibrary.bundled.adding(customExercises.map(LibraryExercise.init))
    }

    private var units: Units {
        Units(profile)
    }

    private var matching: [Workout] {
        var filter = filter
        filter.dates = range.interval()
        return WorkoutLog.workouts(workouts, matching: filter, library: library)
    }

    private var goldWorkouts: Set<PersistentIdentifier> {
        Set(records.compactMap { $0.set?.exercise?.workout?.persistentModelID })
    }

    public var body: some View {
        let weeks = WorkoutLog.weeks(matching)
        let gold = goldWorkouts
        BrandList {
            ForEach(weeks) { week in
                Section {
                    ForEach(week.workouts) { workout in
                        NavigationLink {
                            WorkoutDetailView(workout: workout, profile: profile)
                        } label: {
                            WorkoutRow(
                                workout: workout, units: units, hasGold: gold.contains(workout.persistentModelID))
                        }
                    }
                } header: {
                    Text(HistoryCopy.weekOf(week.start.formatted(.dateTime.month(.abbreviated).day())))
                        .bedrockType(.caption)
                        .foregroundStyle(Colors.textMuted)
                }
            }
        }
        .overlay {
            if weeks.isEmpty {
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
        }
        .searchable(text: $filter.text, prompt: Text(HistoryCopy.search))
        .navigationTitle(Text(HistoryCopy.title))
        .toolbar {
            ToolbarItem {
                LogFilterMenu(filter: $filter, range: $range, plan: plan)
            }
        }
        .navigationDestination(item: $opened) { workout in
            WorkoutDetailView(workout: workout, profile: profile)
        }
        .onChange(of: consumingOpenRequest, initial: true) { _, request in
            guard let request else { return }
            consumingOpenRequest = nil
            opened = workouts.first { $0.id == request.workoutID && $0.endedAt != nil }
        }
    }
}

/// The icon fills in when something is filtered, so it isn't told by colour.
struct LogFilterMenu: View {
    @Binding var filter: WorkoutLog.Filter
    @Binding var range: HistoryView.DateRange
    let plan: Plan?

    var body: some View {
        Menu {
            if let plan {
                Picker(selection: $filter.planID) {
                    Text(HistoryCopy.allPlans).tag(UUID?.none)
                    Text(HistoryCopy.thisPlan).tag(UUID?.some(plan.id))
                } label: {
                    Text(HistoryCopy.thisPlan)
                }
            }
            Picker(selection: $range) {
                ForEach(HistoryView.DateRange.allCases, id: \.self) { range in
                    Text(range.label).tag(range)
                }
            } label: {
                Text(HistoryCopy.anyTime)
            }
        } label: {
            Label {
                Text(HistoryCopy.filters)
            } icon: {
                Image(
                    systemName: filter.planID == nil && range == .any
                        ? "line.3.horizontal.decrease.circle" : "line.3.horizontal.decrease.circle.fill")
            }
        }
    }
}

struct WorkoutRow: View {
    let workout: Workout
    let units: Units
    let hasGold: Bool
    /// The detail screen edits the title right above this row, so it leaves it out there.
    var showsTitle = true

    var body: some View {
        let summary = WorkoutSummary(workout)
        HStack(alignment: .firstTextBaseline) {
            VStack(alignment: .leading, spacing: Space.s1) {
                Text(workout.startedAt, format: .dateTime.weekday(.wide).day().month())
                    .bedrockType(.caption)
                    .foregroundStyle(Colors.textMuted)
                if showsTitle {
                    Text(verbatim: workout.title)
                        .bedrockType(.title3)
                        .foregroundStyle(Colors.text)
                }
                Text(verbatim: line(summary))
                    .bedrockType(.callout.numeric)
                    .foregroundStyle(Colors.textMuted)
            }
            Spacer()
            if hasGold {
                Image(systemName: "medal.fill")
                    .foregroundStyle(Colors.reward)
                    .accessibilityLabel(Text(LogCopy.turnedToGold))
            }
        }
        .accessibilityElement(children: .combine)
    }

    private func line(_ summary: WorkoutSummary) -> String {
        var parts = [Units.clock(seconds: summary.duration), String(localized: HistoryCopy.setsCount(summary.sets))]
        if summary.volumeKg > 0 {
            parts.append(units.formatWeight(kg: summary.volumeKg))
        }
        return parts.joined(separator: " · ")
    }
}
