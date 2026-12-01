import SwiftData
import SwiftUI
import TransmuteCore
import TransmuteIntelligence
import TransmuteUI

public struct PlanView: View {
    @Bindable var plan: Plan
    let profile: Profile
    let service: any IntelligenceService
    let device: String

    @Environment(\.modelContext) private var context
    @State private var openWeeks: Set<Int> = []
    @State private var showsRebrew = false

    public init(plan: Plan, profile: Profile, service: any IntelligenceService, device: String) {
        self.plan = plan
        self.profile = profile
        self.service = service
        self.device = device
    }

    private var currentWeek: Int {
        PlanCalendar(plan: plan).clampedWeek(containing: .now)
    }

    private var units: Units {
        Units(profile)
    }

    public var body: some View {
        BrandList {
            Section {
                header
            }
            ForEach(1...max(1, plan.weekCount), id: \.self) { week in
                Section {
                    DisclosureGroup(isExpanded: binding(for: week)) {
                        ForEach(plan.orderedDays.filter { $0.week == week }) { day in
                            NavigationLink {
                                PlanDayView(day: day, plan: plan, profile: profile, service: service)
                            } label: {
                                PlanDayRow(day: day, date: PlanCalendar(plan: plan).date(of: day))
                            }
                        }
                    } label: {
                        weekLabel(week)
                    }
                }
            }
        }
        .navigationTitle(Text(BrewCopy.activePlan))
        .toolbar {
            UndoButtons()
            ToolbarItem {
                Menu {
                    Button {
                        showsRebrew = true
                    } label: {
                        Label {
                            Text(Copy.rebrew)
                        } icon: {
                            Image(systemName: "sparkles")
                        }
                    }
                    NavigationLink {
                        PlanHistoryView(profile: profile, service: service, device: device)
                    } label: {
                        Label {
                            Text(PlanCopy.plans)
                        } icon: {
                            Image(systemName: "clock.arrow.circlepath")
                        }
                    }
                } label: {
                    Label {
                        Text(PlanCopy.plans)
                    } icon: {
                        Image(systemName: "ellipsis.circle")
                    }
                }
            }
        }
        .sheet(isPresented: $showsRebrew) {
            RebrewSheet(plan: plan, profile: profile, service: service, currentWeek: currentWeek)
        }
        .onAppear {
            if openWeeks.isEmpty { openWeeks = [currentWeek] }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: Space.s3) {
            Text(verbatim: plan.name)
                .bedrockType(.title1)
                .foregroundStyle(Colors.text)
                .accessibilityAddTraits(.isHeader)
            if !plan.goalSummary.isEmpty {
                Text(verbatim: plan.goalSummary)
                    .bedrockType(.title3)
                    .foregroundStyle(Colors.textMuted)
            }
            if !plan.rationale.isEmpty {
                Text(Copy.whyThisPlan(plan.rationale))
                    .bedrockType(.body)
                    .foregroundStyle(Colors.text)
            }
            if !plan.phases.isEmpty {
                PhaseBar(phases: plan.phases, weekCount: plan.weekCount, currentWeek: currentWeek)
            }
            if let brewedBy = plan.brewedBy {
                Text(verbatim: brewedBy)
                    .bedrockType(.caption)
                    .foregroundStyle(Colors.textMuted)
            }
        }
        .padding(.vertical, Space.s1)
    }

    private func weekLabel(_ week: Int) -> some View {
        HStack {
            Text(BrewCopy.week(week))
                .bedrockType(.title3)
                .foregroundStyle(Colors.text)
            if week == currentWeek {
                Badge(text: PlanCopy.thisWeek, kind: .now)
            }
            if plan.phase(forWeek: week)?.isDeload == true {
                Badge(text: BrewCopy.deload, kind: .quiet)
            }
        }
        .accessibilityElement(children: .combine)
    }

    private func binding(for week: Int) -> Binding<Bool> {
        Binding {
            openWeeks.contains(week)
        } set: { isOpen in
            if isOpen { openWeeks.insert(week) } else { openWeeks.remove(week) }
        }
    }
}

/// A small filled tag. Always text, so its meaning doesn't rest on colour.
struct Badge: View {
    enum Kind {
        /// This week: "now" in coral.
        case now
        /// The active plan.
        case primary
        /// A deload week, which needs no emphasis.
        case quiet
    }

    let text: LocalizedStringResource
    let kind: Kind

    var body: some View {
        Text(text)
            .bedrockType(.caption)
            .padding(.horizontal, Space.s2)
            .padding(.vertical, Space.s1)
            .foregroundStyle(foreground)
            .background(fill, in: .rect(cornerRadius: Radius.xs))
    }

    private var fill: Color {
        switch kind {
        case .now: Colors.accent
        case .primary: Colors.primary
        case .quiet: Colors.bgMuted
        }
    }

    private var foreground: Color {
        switch kind {
        case .now: Colors.onAccent
        case .primary: Colors.onPrimary
        case .quiet: Colors.text
        }
    }
}

struct PlanDayRow: View {
    let day: PlanDay
    let date: Date

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s1) {
            HStack(alignment: .firstTextBaseline) {
                Text(date, format: .dateTime.weekday(.wide))
                    .bedrockType(.caption)
                    .foregroundStyle(Colors.textMuted)
                if day.isEdited {
                    Image(systemName: "pencil")
                        .foregroundStyle(Colors.textMuted)
                        .accessibilityLabel(Text(PlanCopy.edited))
                }
                if !(day.workouts ?? []).isEmpty {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(Colors.success)
                        .accessibilityLabel(Text(PlanCopy.logged))
                }
            }
            Text(verbatim: day.focus)
                .bedrockType(.title3)
                .foregroundStyle(Colors.text)
            Text(
                verbatim: [
                    String(localized: BrewCopy.exercisesCount(day.orderedExercises.count)),
                    String(localized: BrewCopy.minutes(day.estimatedMinutes)),
                ].joined(separator: " · ")
            )
            .bedrockType(.callout)
            .foregroundStyle(Colors.textMuted)
        }
        .accessibilityElement(children: .combine)
    }
}

struct UndoButtons: ToolbarContent {
    @Environment(\.modelContext) private var context

    var body: some ToolbarContent {
        ToolbarItemGroup {
            Button {
                context.undoManager?.undo()
            } label: {
                Label {
                    Text(PlanCopy.undo)
                } icon: {
                    Image(systemName: "arrow.uturn.backward")
                }
            }
            .keyboardShortcut("z", modifiers: .command)
            Button {
                context.undoManager?.redo()
            } label: {
                Label {
                    Text(PlanCopy.redo)
                } icon: {
                    Image(systemName: "arrow.uturn.forward")
                }
            }
            .keyboardShortcut("z", modifiers: [.command, .shift])
        }
    }
}
