import Charts
import SwiftUI
import TransmuteCore
import TransmuteUI

struct MaxChartCard: View {
    let lifts: [String]
    let workouts: [Workout]
    let records: [PersonalRecord]
    let units: Units

    @State private var picked: String?
    let library = ExerciseLibrary.bundled

    private var lift: String? {
        picked.flatMap { lifts.contains($0) ? $0 : nil } ?? lifts.first
    }

    var body: some View {
        if let lift {
            let points = ProgressStats.maxTrend(of: lift, workouts: workouts, records: records)
            ProgressCard(title: ProgressCopy.estimatedMax) {
                if lifts.count > 1 {
                    Picker(selection: Binding(get: { lift }, set: { picked = $0 })) {
                        ForEach(lifts, id: \.self) { id in
                            Text(verbatim: library.exercise(id: id)?.name ?? id).tag(id)
                        }
                    } label: {
                        Text(ProgressCopy.lift)
                    }
                    .labelsHidden()
                }
                Chart(points) { point in
                    LineMark(
                        x: .value(Text(ProgressCopy.date), point.date),
                        y: .value(Text(ProgressCopy.estimatedMax), units.displayWeight(kg: point.kg))
                    )
                    .foregroundStyle(ChartSeries.main)
                    PointMark(
                        x: .value(Text(ProgressCopy.date), point.date),
                        y: .value(Text(ProgressCopy.estimatedMax), units.displayWeight(kg: point.kg))
                    )
                    // Records are gold and a different shape, so colour isn't the only signal.
                    .foregroundStyle(point.isRecord ? Colors.reward : ChartSeries.main)
                    .symbol(point.isRecord ? .diamond : .circle)
                    .symbolSize(point.isRecord ? 90 : 30)
                }
                .chartYAxisLabel { ChartAxisTitle(text: units.weightSymbol) }
                .chartYScale(domain: .automatic(includesZero: false))
                .chartAxes()
                .frame(height: 200)
                Text(ProgressCopy.estimatedMaxHelp)
                    .bedrockType(.caption)
                    .foregroundStyle(Colors.textMuted)
            }
        }
    }
}

struct VolumeChartCard: View {
    let workouts: [Workout]
    let units: Units

    @State private var grouping = ProgressStats.VolumeGrouping.category

    private struct Segment: Identifiable {
        let weekStart: Date
        let group: String
        let value: Double
        var id: String { "\(weekStart.timeIntervalSince1970)-\(group)" }
    }

    /// The biggest groups the legend names; the rest are merged into one "other".
    private static let legendLimit = 5

    private var segments: [Segment] {
        let weeks = ProgressStats.weeklyVolume(workouts, by: grouping)
        var totals: [String: Double] = [:]
        for slice in weeks.flatMap(\.slices) {
            totals[slice.group, default: 0] += slice.kg
        }
        let top = Set(totals.sorted { $0.value > $1.value }.prefix(Self.legendLimit).map(\.key))
        let other = String(localized: ProgressCopy.other)
        return weeks.flatMap { week in
            var merged: [String: Double] = [:]
            for slice in week.slices {
                merged[top.contains(slice.group) ? name(of: slice.group) : other, default: 0] += slice.kg
            }
            return merged.sorted { $0.key < $1.key }.map {
                Segment(weekStart: week.weekStart, group: $0.key, value: units.displayWeight(kg: $0.value))
            }
        }
    }

    private func name(of group: String) -> String {
        if group == ProgressStats.otherGroup { return String(localized: ProgressCopy.other) }
        switch grouping {
        case .category: return ExerciseCategory(rawValue: group).map { String(localized: $0.label) } ?? group
        case .muscle: return Muscle(rawValue: group).map { String(localized: $0.label) } ?? group
        }
    }

    var body: some View {
        let segments = segments
        if !segments.isEmpty {
            ProgressCard(title: ProgressCopy.weeklyVolume) {
                Picker(selection: $grouping) {
                    Text(ProgressCopy.byCategory).tag(ProgressStats.VolumeGrouping.category)
                    Text(ProgressCopy.byMuscle).tag(ProgressStats.VolumeGrouping.muscle)
                } label: {
                    Text(ProgressCopy.split)
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                Chart(segments) { segment in
                    BarMark(
                        x: .value(Text(ProgressCopy.week), segment.weekStart, unit: .weekOfYear),
                        y: .value(Text(ProgressCopy.weeklyVolume), segment.value)
                    )
                    .foregroundStyle(by: .value(Text(ProgressCopy.split), segment.group))
                }
                .chartForegroundStyleScale(range: ChartSeries.groups)
                .chartYAxisLabel { ChartAxisTitle(text: units.weightSymbol) }
                .chartAxes()
                .frame(height: 220)
            }
        }
    }
}

struct BodyweightChartCard: View {
    let points: [ProgressStats.BodyweightPoint]
    let units: Units

    var body: some View {
        if points.count > 1 {
            ProgressCard(title: ProgressCopy.bodyweight) {
                Chart(points) { point in
                    PointMark(
                        x: .value(Text(ProgressCopy.date), point.date),
                        y: .value(Text(ProgressCopy.bodyweight), units.displayWeight(kg: point.kg))
                    )
                    .foregroundStyle(ChartSeries.readings)
                    .symbolSize(20)
                    LineMark(
                        x: .value(Text(ProgressCopy.date), point.date),
                        y: .value(Text(ProgressCopy.trend), units.displayWeight(kg: point.trendKg))
                    )
                    .foregroundStyle(ChartSeries.main)
                    .interpolationMethod(.monotone)
                }
                .chartYAxisLabel { ChartAxisTitle(text: units.weightSymbol) }
                .chartYScale(domain: .automatic(includesZero: false))
                .chartAxes()
                .frame(height: 180)
                Text(ProgressCopy.trend)
                    .bedrockType(.caption)
                    .foregroundStyle(Colors.textMuted)
            }
        }
    }
}

struct ConditioningChartCard: View {
    let series: ProgressStats.ConditioningSeries

    private var measure: LocalizedStringResource {
        switch series.metric {
        case .rounds: ProgressCopy.rounds
        case .pace: ProgressCopy.pace
        case .longestTime: ProgressCopy.longestTime
        case .reps: ProgressCopy.mostReps
        }
    }

    var body: some View {
        ProgressCard(title: LocalizedStringResource(stringLiteral: series.name)) {
            Chart(series.points) { point in
                LineMark(
                    x: .value(Text(ProgressCopy.date), point.date), y: .value(Text(measure), point.value)
                )
                .foregroundStyle(ChartSeries.conditioning)
                PointMark(
                    x: .value(Text(ProgressCopy.date), point.date), y: .value(Text(measure), point.value)
                )
                .foregroundStyle(ChartSeries.conditioning)
            }
            .chartYScale(domain: .automatic(includesZero: false))
            .chartAxes()
            .frame(height: 150)
            Text(measure)
                .bedrockType(.caption)
                .foregroundStyle(Colors.textMuted)
        }
    }
}

struct AdherenceChartCard: View {
    let weeks: [ProgressStats.WeekAdherence]

    var body: some View {
        ProgressCard(title: ProgressCopy.adherence) {
            Chart(weeks) { week in
                BarMark(
                    x: .value(Text(ProgressCopy.week), String(localized: ProgressCopy.planWeek(week.week))),
                    y: .value(Text(ProgressCopy.planned), week.planned)
                )
                .foregroundStyle(Colors.bgMuted)
                BarMark(
                    x: .value(Text(ProgressCopy.week), String(localized: ProgressCopy.planWeek(week.week))),
                    y: .value(Text(ProgressCopy.done), week.done), width: .ratio(0.5)
                )
                .foregroundStyle(week.isHit ? Colors.success : ChartSeries.main)
                .annotation(position: .top) {
                    Text(verbatim: "\(week.done)/\(week.planned)")
                        .bedrockType(.caption.numeric)
                        .foregroundStyle(Colors.textMuted)
                }
            }
            .chartAxes(showsY: false)
            .chartYAxis(.hidden)
            .frame(height: 160)
        }
    }
}

/// Chart colours. Series come from Bedrock's ramps, which hold their hue in both appearances;
/// state (a record, a week that was hit) keeps its signal colour at the call site.
enum ChartSeries {
    static let main = Palette.indigo500
    static let conditioning = Palette.coral500
    /// Single readings behind a trend line.
    static let readings = Palette.paper500
    /// One colour per named group, in the order the chart assigns them.
    static let groups = [
        Palette.indigo500, Palette.coral500, Palette.sage500, Palette.rose500, Palette.violet500, Palette.paper500,
    ]
}

/// A chart's axis title, such as the weight unit.
struct ChartAxisTitle: View {
    let text: String

    var body: some View {
        Text(verbatim: text)
            .bedrockType(.caption)
            .foregroundStyle(Colors.textMuted)
    }
}

/// Bedrock's caption figures, gridlines and ticks on a chart's axes. An `AxisValueLabel` isn't a
/// view, so `.bedrockType` can't reach it; the font is built here from the environment's font
/// set and Bold Text instead.
private struct ChartAxes: ViewModifier {
    let showsY: Bool

    @Environment(\.bedrockFontSet) private var fontSet
    @Environment(\.legibilityWeight) private var legibilityWeight

    func body(content: Content) -> some View {
        let font = Font.bedrock(.caption.numeric, fontSet: fontSet, bold: legibilityWeight == .bold)
        let styled =
            content
            .chartXAxis {
                AxisMarks { _ in
                    AxisGridLine().foregroundStyle(Colors.border)
                    AxisTick().foregroundStyle(Colors.borderStrong)
                    AxisValueLabel().font(font).foregroundStyle(Colors.textMuted)
                }
            }
        if showsY {
            styled
                .chartYAxis {
                    AxisMarks { _ in
                        AxisGridLine().foregroundStyle(Colors.border)
                        AxisValueLabel().font(font).foregroundStyle(Colors.textMuted)
                    }
                }
        } else {
            styled
        }
    }
}

extension View {
    /// Bedrock's type and lines on a chart's axes. `showsY` is false for a chart that hides its
    /// side axis, which would otherwise come back.
    func chartAxes(showsY: Bool = true) -> some View {
        modifier(ChartAxes(showsY: showsY))
    }
}
