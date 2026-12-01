import SwiftUI
import TransmuteCore
import TransmuteUI
import WidgetKit

/// Its own widget, because the Today one already fills its three lines.
struct WeekWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: TodayGlance.watchWeekWidgetKind, provider: TodayProvider()) { entry in
            WeekWidgetView(glance: entry.glance)
                .bedrockRoot()
        }
        .configurationDisplayName(Text(GlanceCopy.thisWeek))
        .description(Text(GlanceCopy.weekDescription))
        .supportedFamilies([.accessoryCircular, .accessoryRectangular])
    }
}

struct WeekWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let glance: TodayGlance

    var body: some View {
        content
            .containerBackground(for: .widget) { Colors.bg }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(verbatim: spoken))
    }

    @ViewBuilder private var content: some View {
        switch family {
        case .accessoryCircular: CircularWeek(glance: glance)
        default: RectangularWeek(glance: glance)
        }
    }

    private var spoken: String {
        [
            String(localized: GlanceCopy.thisWeek),
            GlanceCopy.spokenWeek(glance) ?? String(localized: GlanceCopy.nothingThisWeek),
        ]
        .joined(separator: ". ")
    }
}

struct CircularWeek: View {
    let glance: TodayGlance

    var body: some View {
        if glance.week.planned > 0 {
            Gauge(value: Double(min(glance.week.done, glance.week.planned)), in: 0...Double(glance.week.planned)) {
                EmptyView()
            } currentValueLabel: {
                Text(verbatim: GlanceCopy.figure(glance.week))
                    .bedrockType(.callout.numeric)
            }
            .gaugeStyle(.accessoryCircularCapacity)
            .tint(Colors.success)
            .widgetAccentable()
        } else {
            WidgetMark()
        }
    }
}

struct RectangularWeek: View {
    let glance: TodayGlance

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s1) {
            Text(GlanceCopy.thisWeek)
                .bedrockType(.title3)
                .foregroundStyle(Colors.primaryText)
                .widgetAccentable()
            if glance.week.planned > 0 {
                HStack(spacing: Space.s2) {
                    Text(verbatim: GlanceCopy.figure(glance.week))
                        .bedrockType(.title3.numeric)
                    WeekPills(week: glance.week, height: 6)
                }
            } else {
                Text(GlanceCopy.nothingThisWeek)
                    .bedrockType(.body)
            }
            if glance.streakWeeks > 0 {
                StreakLabel(weeks: glance.streakWeeks, style: .body)
            }
        }
        .lineLimit(1)
        .minimumScaleFactor(0.8)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

#Preview("Week, rectangular", as: .accessoryRectangular) {
    WeekWidget()
} timeline: {
    TodayEntry(date: .now, glance: .sample)
    TodayEntry(date: .now, glance: TodayGlance(day: .rest, streakWeeks: 12, week: .init(done: 4, planned: 4)))
    TodayEntry(date: .now, glance: TodayGlance(day: .session("Lower A"), week: .init(done: 0, planned: 3)))
    TodayEntry(date: .now, glance: TodayGlance())
}

#Preview("Week, circular", as: .accessoryCircular) {
    WeekWidget()
} timeline: {
    TodayEntry(date: .now, glance: .sample)
    TodayEntry(date: .now, glance: TodayGlance())
}
