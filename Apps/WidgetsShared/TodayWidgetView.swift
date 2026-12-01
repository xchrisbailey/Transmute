import SwiftUI
import TransmuteCore
import TransmuteUI
import WidgetKit

struct TodayWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let glance: TodayGlance

    var body: some View {
        switch family {
        #if os(iOS)
            case .accessoryCircular, .accessoryRectangular, .accessoryInline:
                AccessoryToday(glance: glance)
        #endif
        case .systemMedium:
            MediumToday(glance: glance)
                .containerBackground(for: .widget) { Colors.bg }
                .widgetURL(DeepLink.today.url)
        default:
            SmallToday(glance: glance)
                .containerBackground(for: .widget) { Colors.bg }
                .widgetURL(DeepLink.today.url)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text(verbatim: GlanceCopy.spokenInFull(glance)))
        }
    }
}

struct SmallToday: View {
    let glance: TodayGlance

    var body: some View {
        if glance.isEmpty {
            EmptyToday()
        } else {
            VStack(alignment: .leading, spacing: Space.s2) {
                DayBlock(glance: glance)
                Spacer(minLength: 0)
                if glance.week.planned > 0 {
                    WeekFooter(glance: glance)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
    }
}

struct MediumToday: View {
    let glance: TodayGlance

    var body: some View {
        if glance.isEmpty {
            EmptyToday()
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text(verbatim: GlanceCopy.spokenInFull(glance)))
        } else {
            HStack(alignment: .top, spacing: Space.s4) {
                DayBlock(glance: glance)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(Text(verbatim: GlanceCopy.spoken(glance)))
                VStack(alignment: .leading, spacing: Space.s2) {
                    WeekBlock(glance: glance)
                    Spacer(minLength: 0)
                    if glance.isToDo || glance.isRunning {
                        BeginButton(isRunning: glance.isRunning)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            }
        }
    }
}

struct DayBlock: View {
    let glance: TodayGlance

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s1) {
            status
                .bedrockType(.caption)
            Text(verbatim: GlanceCopy.title(glance))
                .bedrockType(.title3)
                .foregroundStyle(Colors.text)
                .lineLimit(2)
                .minimumScaleFactor(0.8)
                .widgetAccentable()
            if let lift = glance.nextLift {
                VStack(alignment: .leading, spacing: 0) {
                    if !glance.isToDo && !glance.isRunning {
                        Text(GlanceCopy.nextUp)
                            .bedrockType(.caption)
                            .foregroundStyle(Colors.textMuted)
                    }
                    Text(verbatim: lift.name)
                        .bedrockType(.callout)
                        .foregroundStyle(Colors.text)
                    if let detail = lift.detail {
                        Text(verbatim: detail)
                            .bedrockType(.callout.numeric)
                            .foregroundStyle(Colors.text)
                    }
                }
                .lineLimit(1)
                .minimumScaleFactor(0.75)
                .padding(.top, Space.s1)
            }
        }
    }

    /// Each state has its own words and symbol, so it reads without the colour.
    @ViewBuilder private var status: some View {
        if glance.isRunning {
            Label {
                Text(GlanceCopy.inProgress)
            } icon: {
                Image(systemName: "record.circle")
            }
            .labelStyle(StatusLabelStyle())
            .foregroundStyle(Colors.accentText)
        } else if glance.isDone {
            Label {
                Text(GlanceCopy.done)
            } icon: {
                Image(systemName: "checkmark.circle.fill")
            }
            .labelStyle(StatusLabelStyle())
            .foregroundStyle(Colors.successText)
        } else {
            Text(GlanceCopy.today)
                .foregroundStyle(Colors.textMuted)
        }
    }
}

/// A symbol tight against its word, where the system's label would space them for a list.
private struct StatusLabelStyle: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: Space.s1) {
            configuration.icon
            configuration.title
        }
        .lineLimit(1)
    }
}

struct WeekFooter: View {
    let glance: TodayGlance

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s1) {
            WeekPills(week: glance.week)
            HStack(spacing: Space.s1) {
                Text(verbatim: GlanceCopy.figure(glance.week))
                    .bedrockType(.caption.numeric)
                    .foregroundStyle(Colors.text)
                if glance.streakWeeks > 0 {
                    Spacer(minLength: 0)
                    StreakLabel(weeks: glance.streakWeeks, isShort: true)
                        .foregroundStyle(Colors.text)
                } else {
                    Text(GlanceCopy.thisWeekSuffix)
                        .bedrockType(.caption)
                        .foregroundStyle(Colors.textMuted)
                }
            }
            .lineLimit(1)
            .minimumScaleFactor(0.8)
        }
    }
}

struct WeekBlock: View {
    let glance: TodayGlance

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s1) {
            Text(GlanceCopy.thisWeek)
                .bedrockType(.caption)
                .foregroundStyle(Colors.textMuted)
            if glance.week.planned > 0 {
                HStack(spacing: Space.s2) {
                    Text(verbatim: GlanceCopy.figure(glance.week))
                        .bedrockType(.title2.numeric)
                        .foregroundStyle(Colors.text)
                    WeekPills(week: glance.week, height: 6)
                }
            } else {
                Text(GlanceCopy.nothingThisWeek)
                    .bedrockType(.callout)
                    .foregroundStyle(Colors.text)
            }
            if glance.streakWeeks > 0 {
                StreakLabel(weeks: glance.streakWeeks)
                    .foregroundStyle(Colors.text)
            }
        }
        .lineLimit(1)
        .minimumScaleFactor(0.75)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(
            Text(verbatim: GlanceCopy.spokenWeek(glance) ?? String(localized: GlanceCopy.nothingThisWeek)))
    }
}

/// Outlined where the Home Screen is tinted, so the words stay readable.
struct BeginButton: View {
    @Environment(\.widgetRenderingMode) private var renderingMode
    let isRunning: Bool

    var body: some View {
        Link(destination: DeepLink.beginToday.url) {
            label
        }
    }

    /// In full colour it's the primary action's fill. Tinted and vibrant Home Screens draw
    /// it in the system's hierarchical style instead, which they recolour.
    var label: some View {
        Text(isRunning ? GlanceCopy.resume : Copy.beginWork)
            .bedrockType(.callout)
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .padding(.horizontal, Space.s3)
            .frame(maxWidth: .infinity, minHeight: 32)
            .foregroundStyle(renderingMode == .fullColor ? AnyShapeStyle(Colors.onPrimary) : AnyShapeStyle(.primary))
            .background {
                if renderingMode == .fullColor {
                    Capsule().fill(Colors.primary)
                } else {
                    Capsule().strokeBorder(.primary, lineWidth: 1.5)
                        .widgetAccentable()
                }
            }
    }
}

struct EmptyToday: View {
    var body: some View {
        VStack(alignment: .leading, spacing: Space.s2) {
            WidgetMark()
                .frame(width: 36, height: 36)
            Spacer(minLength: 0)
            Text(verbatim: "Transmute")
                .bedrockType(.title3)
                .foregroundStyle(Colors.text)
                .widgetAccentable()
            Text(GlanceCopy.noPlan)
                .bedrockType(.caption)
                .foregroundStyle(Colors.textMuted)
                .lineLimit(3)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}

extension TodayEntry {
    fileprivate static let samples: [TodayEntry] = [
        TodayEntry(date: .now, glance: .sample),
        TodayEntry(
            date: .now,
            glance: TodayGlance(
                day: .session("Speed, agility and conditioning"), isRunning: true,
                nextLift: .init(name: "Plank", sets: 3, amount: "0:45", spokenAmount: "45 seconds"),
                streakWeeks: 12, week: .init(done: 2, planned: 3))),
        TodayEntry(
            date: .now,
            glance: TodayGlance(
                day: .rest,
                nextLift: .init(
                    name: "Half-kneeling landmine press", sets: 3, amount: "8", load: "176.5 lb", spokenAmount: "8",
                    spokenLoad: "176.5 pounds"), week: .init(done: 1, planned: 4))),
        TodayEntry(
            date: .now,
            glance: TodayGlance(
                day: .session("Lower A"), isDone: true,
                nextLift: .init(name: "Acceleration sprint", sets: 6, amount: "10 m", spokenAmount: "10 metres"),
                streakWeeks: 4, week: .init(done: 3, planned: 3))),
        TodayEntry(date: .now, glance: TodayGlance()),
    ]
}

#Preview("Small", as: .systemSmall) {
    TodayWidget()
} timeline: {
    TodayEntry.samples[0]
    TodayEntry.samples[1]
    TodayEntry.samples[2]
    TodayEntry.samples[3]
    TodayEntry.samples[4]
}

#Preview("Medium", as: .systemMedium) {
    TodayWidget()
} timeline: {
    TodayEntry.samples[0]
    TodayEntry.samples[1]
    TodayEntry.samples[2]
    TodayEntry.samples[3]
    TodayEntry.samples[4]
}

#if os(iOS)
    #Preview("Lock Screen, rectangular", as: .accessoryRectangular) {
        TodayWidget()
    } timeline: {
        TodayEntry.samples[0]
        TodayEntry.samples[1]
        TodayEntry.samples[3]
        TodayEntry.samples[4]
    }

    #Preview("Lock Screen, circular", as: .accessoryCircular) {
        TodayWidget()
    } timeline: {
        TodayEntry.samples[0]
        TodayEntry.samples[4]
    }

    #Preview("Lock Screen, inline", as: .accessoryInline) {
        TodayWidget()
    } timeline: {
        TodayEntry.samples[0]
        TodayEntry.samples[3]
    }
#endif
