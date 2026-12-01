import SwiftData
import SwiftUI
import TransmuteCore
import TransmuteIntelligence
import TransmutePlanUI
import TransmuteUI

public struct TodayView: View {
    let plan: Plan?
    let profile: Profile

    @Environment(\.modelContext) private var context
    @Environment(\.sessionLink) private var link
    @Environment(\.health) private var health
    @Environment(\.effortDisplay) private var effort
    @State private var showsMirrored = false
    @Query(filter: #Predicate<Workout> { $0.endedAt == nil }, sort: \Workout.startedAt, order: .reverse)
    private var running: [Workout]
    @State private var session: Workout?
    @State private var resumedAtLaunch = false
    @Binding var consumingBeginRequest: WorkoutBeginRequest?
    let library = ExerciseLibrary.bundled

    public init(
        plan: Plan?, profile: Profile, consumingBeginRequest: Binding<WorkoutBeginRequest?> = .constant(nil)
    ) {
        self.plan = plan
        self.profile = profile
        _consumingBeginRequest = consumingBeginRequest
    }

    private var runningState: RunningWorkoutState {
        RunningWorkoutState(running: running.first, device: link?.device ?? .phone, session: session)
    }

    /// A workout is already going, here or on the watch.
    private var isBusy: Bool {
        !running.isEmpty || link?.mirrored?.isFinished == false
    }

    private var units: Units {
        Units(profile)
    }

    public var body: some View {
        BrandList {
            if let link, let mirrored = link.mirrored, !mirrored.isFinished {
                Section {
                    Button {
                        showsMirrored = true
                    } label: {
                        Label {
                            VStack(alignment: .leading) {
                                Text(LogCopy.onWatch)
                                    .bedrockType(.title3)
                                Text(verbatim: mirrored.title)
                                    .bedrockType(.callout)
                                    .foregroundStyle(Colors.textMuted)
                            }
                        } icon: {
                            Image(systemName: "applewatch")
                                .foregroundStyle(Colors.accent)
                        }
                        .frame(minHeight: 44)
                    }
                }
            } else if let workout = running.first {
                Section {
                    Button {
                        open(workout)
                    } label: {
                        Label {
                            VStack(alignment: .leading) {
                                Text(LogCopy.resume)
                                    .bedrockType(.title3)
                                Text(verbatim: workout.title)
                                    .bedrockType(.callout)
                                    .foregroundStyle(Colors.textMuted)
                            }
                        } icon: {
                            Image(systemName: "play.circle.fill")
                                .foregroundStyle(Colors.accent)
                        }
                        .frame(minHeight: 44)
                    }
                }
            }
            if let plan {
                planned(TodayPlan(plan: plan), in: plan)
            }
            Section {
                Button {
                    begin(nil)
                } label: {
                    Label {
                        Text(LogCopy.logWorkout)
                            .bedrockType(.body)
                    } icon: {
                        Image(systemName: "plus")
                    }
                    .frame(minHeight: 44)
                }
                .disabled(isBusy)
                NavigationLink {
                    RecordsView(since: plan?.startDate, units: units)
                } label: {
                    Label {
                        Text(LogCopy.records)
                            .bedrockType(.body)
                    } icon: {
                        Image(systemName: "medal")
                    }
                    .frame(minHeight: 44)
                }
            }
        }
        .navigationTitle(Text(LogCopy.today))
        .onAppear {
            if !resumedAtLaunch, case .resumable(let workout) = runningState {
                resumedAtLaunch = true
                open(workout)
            }
        }
        .onChange(of: link?.mirrored == nil) { _, isGone in
            if isGone { showsMirrored = false }
        }
        .onChange(of: consumingBeginRequest, initial: true) { _, request in
            guard request != nil else { return }
            consumingBeginRequest = nil
            beginNext()
        }
        #if os(iOS)
            .fullScreenCover(item: $session) { workout in
                SessionView(workout: workout, profile: profile) { session = nil }
            }
            .fullScreenCover(isPresented: $showsMirrored) {
                if let link {
                    MirroredSessionView(link: link, units: units) { showsMirrored = false }
                }
            }
        #else
            .sheet(item: $session) { workout in
                SessionView(workout: workout, profile: profile) { session = nil }
                .frame(minWidth: 480, minHeight: 640)
            }
        #endif
    }

    @ViewBuilder private func planned(_ today: TodayPlan, in plan: Plan) -> some View {
        if let day = today.day {
            Section {
                header(day, in: plan)
                if today.isDone {
                    Text(LogCopy.doneToday)
                        .bedrockType(.body)
                        .foregroundStyle(Colors.successText)
                }
            }
            if !today.isDone {
                reasonSection(day)
            }
            Section {
                ForEach(day.orderedExercises) { planned in
                    VStack(alignment: .leading, spacing: Space.s1) {
                        Text(verbatim: library.exercise(id: planned.exerciseID)?.name ?? planned.exerciseID)
                            .bedrockType(.title3)
                            .foregroundStyle(Colors.text)
                        Text(verbatim: SetTargets(planned.orderedSets).summary(units: units, showing: effort))
                            .bedrockType(.callout.numeric)
                            .foregroundStyle(Colors.textMuted)
                    }
                    .accessibilityElement(children: .combine)
                }
            }
            if !today.isDone {
                Section {
                    Button {
                        begin(day)
                    } label: {
                        Text(Copy.beginWork)
                            .bedrockType(.title3)
                            .foregroundStyle(isBusy ? AnyShapeStyle(.secondary) : AnyShapeStyle(Colors.onPrimary))
                            .frame(maxWidth: .infinity, minHeight: 52)
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(isBusy)
                    .listRowBackground(Color.clear)
                }
            } else if let next = today.next {
                Section {
                    nextLine(next, in: plan)
                }
            }
        } else {
            restDay(today, in: plan)
        }
    }
}

extension TodayView {
    private func restDay(_ today: TodayPlan, in plan: Plan) -> some View {
        Section {
            VStack(alignment: .leading, spacing: Space.s2) {
                Text(BrewCopy.week(today.week))
                    .bedrockType(.caption)
                    .foregroundStyle(Colors.textMuted)
                Text(LogCopy.restDay)
                    .bedrockType(.title1)
                    .foregroundStyle(Colors.text)
                    .accessibilityAddTraits(.isHeader)
                Text(LogCopy.restDayBody)
                    .bedrockType(.body)
                    .foregroundStyle(Colors.textMuted)
            }
            if let next = today.next {
                nextLine(next, in: plan)
            } else {
                Text(LogCopy.planEnded)
                    .bedrockType(.body)
                    .foregroundStyle(Colors.textMuted)
            }
        }
    }

    private func header(_ day: PlanDay, in plan: Plan) -> some View {
        let dayNumber = (plan.orderedDays.filter { $0.week == day.week }.firstIndex { $0 === day } ?? 0) + 1
        return VStack(alignment: .leading, spacing: Space.s2) {
            Text(LogCopy.eyebrow(week: day.week, day: dayNumber))
                .bedrockType(.caption)
                .foregroundStyle(Colors.textMuted)
            Text(verbatim: day.focus)
                .bedrockType(.title1)
                .foregroundStyle(Colors.text)
                .accessibilityAddTraits(.isHeader)
            Text(BrewCopy.minutes(day.estimatedMinutes))
                .bedrockType(.caption)
                .foregroundStyle(Colors.textMuted)
            if !day.notes.isEmpty {
                Text(verbatim: day.notes)
                    .bedrockType(.body)
                    .foregroundStyle(Colors.text)
            }
        }
        .padding(.vertical, Space.s1)
    }

    private func nextLine(_ day: PlanDay, in plan: Plan) -> some View {
        Text(
            LogCopy.next(
                day.focus,
                on: PlanCalendar(plan: plan).date(of: day).formatted(.dateTime.weekday(.wide)))
        )
        .bedrockType(.body)
        .foregroundStyle(Colors.text)
    }

    @ViewBuilder private func reasonSection(_ day: PlanDay) -> some View {
        if let line = fromYourPlan(day) {
            Section {
                VStack(alignment: .leading, spacing: Space.s1) {
                    Text(LogCopy.fromYourPlan)
                        .bedrockType(.caption)
                        .foregroundStyle(Colors.primaryText)
                    Text(line)
                        .bedrockType(.body)
                        .foregroundStyle(Colors.text)
                }
                .accessibilityElement(children: .combine)
            }
        }
    }

    /// The most telling reason today's numbers differ from last time, e.g. "Back squat goes
    /// up 2.5 kg since every set moved well on Monday." Load changes first, then volume.
    private func fromYourPlan(_ day: PlanDay) -> LocalizedStringResource? {
        let ranked: [ProgressionReason.Kind] = [
            .addLoad, .drop, .deload, .rpeUp, .rpeDown, .fromEstimate, .addReps, .addRound, .addTime,
            .addDistance, .faster, .hold, .retry, .holdEffort, .calibrate,
        ]
        let reasons = day.orderedExercises.map { planned in
            let history = (try? ProgressionEngine.history(of: planned.exerciseID, in: context)) ?? []
            return (planned, ProgressionEngine.next(for: planned, history: history, profile: profile).reason)
        }
        for kind in ranked {
            if let (planned, reason) = reasons.first(where: { $0.1.kind == kind }) {
                let name = library.exercise(id: planned.exerciseID)?.name ?? planned.exerciseID
                return ProgressionCopy.sentence(for: reason, exercise: name, units: units)
            }
        }
        return nil
    }

}

extension TodayView {
    /// Goes back into a running workout if there is one; otherwise begins today's session
    /// when it's planned and not yet logged, or a workout off the plan.
    private func beginNext() {
        switch runningState {
        case .onScreen:
            return
        case .resumable(let workout), .ownedElsewhere(let workout):
            open(workout)
        case .none:
            guard !isBusy else { return }
            let today = plan.map { TodayPlan(plan: $0) }
            begin(today.flatMap { $0.isDone ? nil : $0.day })
        }
    }

    private func begin(_ day: PlanDay?) {
        if let day {
            open(WorkoutSession.start(day, profile: profile, in: context))
        } else {
            open(WorkoutSession.startAdHoc(title: String(localized: LogCopy.adHocTitle), in: context))
        }
    }

    /// Shows a running workout and, when there's a watch, wakes it to record heart rate and
    /// mirror the session. Without a watch or Health access the workout runs as before.
    private func open(_ workout: Workout) {
        session = workout
        guard let link, workout.isOwned(by: link.device) else { return }
        link.own(workout, in: context, library: library)
        guard health.isAvailable, !link.live.isMirroring else { return }
        let exercises = workout.orderedExercises.compactMap { library.exercise(id: $0.exerciseID) }
        Task {
            try? await health.requestAccess(.workouts)
            try? await link.live.start(activity: .infer(from: exercises), at: workout.startedAt)
        }
    }
}
