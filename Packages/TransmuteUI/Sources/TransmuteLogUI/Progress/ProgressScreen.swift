import SwiftData
import SwiftUI
import TransmuteCore
import TransmuteIntelligence
import TransmuteUI

public struct ProgressScreen: View {
    let plan: Plan?
    let profile: Profile
    let service: any IntelligenceService

    @Query(filter: #Predicate<Workout> { $0.endedAt != nil }, sort: \Workout.startedAt)
    private var workouts: [Workout]
    @Query private var records: [PersonalRecord]
    let library = ExerciseLibrary.bundled

    public init(plan: Plan?, profile: Profile, service: any IntelligenceService) {
        self.plan = plan
        self.profile = profile
        self.service = service
    }

    private var units: Units {
        Units(profile)
    }

    public var body: some View {
        ScrollView {
            if workouts.isEmpty && (profile.bodyweights ?? []).isEmpty {
                Text(ProgressCopy.empty)
                    .bedrockType(.body)
                    .foregroundStyle(Colors.textMuted)
                    .multilineTextAlignment(.center)
                    .padding(Space.s10)
            } else {
                LazyVGrid(
                    columns: [GridItem(.adaptive(minimum: 320), spacing: Space.s4, alignment: .top)], spacing: Space.s4
                ) {
                    cards
                }
                .padding(Space.s4)
            }
        }
        .background(Colors.bg)
        .navigationTitle(Text(ProgressCopy.title))
    }

    @ViewBuilder private var cards: some View {
        let weeks = plan.map { ProgressStats.adherence(of: $0) } ?? []
        let digest = ProgressStats.digest(plan: plan, workouts: workouts, records: records)
        FiguresCard(
            sessions: plan.map { ProgressStats.sessionsKPI(of: $0) },
            volume: ProgressStats.volumeKPI(workouts),
            bodyweight: ProgressStats.bodyweightKPI(profile.bodyweights ?? [], since: plan?.startDate),
            lifts: ProgressStats.liftKPIs(plan: plan, workouts: workouts, records: records, since: plan?.startDate),
            streak: ProgressStats.streak(weeks), units: units)
        WeekSummaryCard(digest: digest, plan: plan, profile: profile, service: service, units: units)
        MaxChartCard(
            lifts: ProgressStats.keyLifts(of: plan, workouts: workouts), workouts: workouts, records: records,
            units: units)
        VolumeChartCard(workouts: workouts, units: units)
        BodyweightChartCard(points: ProgressStats.bodyweightTrend(profile.bodyweights ?? []), units: units)
        ForEach(ProgressStats.conditioning(workouts)) { series in
            ConditioningChartCard(series: series)
        }
        if !weeks.isEmpty {
            AdherenceChartCard(weeks: weeks)
        }
    }
}

struct ProgressCard<Content: View>: View {
    let title: LocalizedStringResource
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s3) {
            Text(title)
                .bedrockType(.title3)
                .foregroundStyle(Colors.text)
                .accessibilityAddTraits(.isHeader)
            content
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Space.s4)
        .cardSurface()
    }
}

struct FiguresCard: View {
    let sessions: ProgressStats.SessionsKPI?
    let volume: ProgressStats.VolumeKPI
    let bodyweight: ProgressStats.BodyweightKPI?
    let lifts: [ProgressStats.LiftKPI]
    let streak: Int
    let units: Units

    var body: some View {
        ProgressCard(title: ProgressCopy.thisWeek) {
            if streak > 0 {
                VStack(alignment: .leading, spacing: Space.s1) {
                    Label {
                        Text(Copy.streak(weeks: streak))
                            .foregroundStyle(Colors.accentText)
                    } icon: {
                        Image(systemName: "flame.fill")
                            .foregroundStyle(Colors.accent)
                    }
                    .bedrockType(.caption)
                    Text(ProgressCopy.streakHelp)
                        .bedrockType(.caption)
                        .foregroundStyle(Colors.textMuted)
                }
            }
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 130), alignment: .topLeading)], spacing: Space.s3) {
                if let sessions {
                    figure(
                        ProgressCopy.sessions,
                        String(localized: ProgressCopy.sessionsValue(sessions.done, of: sessions.planned)))
                }
                figure(
                    ProgressCopy.volume, units.formatWeight(kg: volume.thisWeekKg),
                    note: volume.changeOnceStarted.map { ProgressCopy.versusLastWeek(Self.percent($0)) })
                if let bodyweight {
                    figure(
                        ProgressCopy.bodyweight, units.formatWeight(kg: bodyweight.currentKg),
                        note: bodyweight.changeKg.map { ProgressCopy.sincePlanStart(signed($0)) })
                }
                ForEach(lifts) { lift in
                    figure(
                        LocalizedStringResource(stringLiteral: lift.name), units.formatWeight(kg: lift.currentKg),
                        note: lift.changeKg.map { ProgressCopy.sincePlanStart(signed($0)) })
                }
            }
        }
    }

    private func figure(_ label: LocalizedStringResource, _ value: String, note: LocalizedStringResource? = nil)
        -> some View
    {
        VStack(alignment: .leading, spacing: Space.s1) {
            Text(label)
                .bedrockType(.caption)
                .foregroundStyle(Colors.textMuted)
                .lineLimit(2)
            Text(verbatim: value)
                .bedrockType(.title2.numeric)
                .foregroundStyle(Colors.text)
            if let note {
                Text(note)
                    .bedrockType(.caption)
                    .foregroundStyle(Colors.textMuted)
            }
        }
        .accessibilityElement(children: .combine)
    }

    /// e.g. "+2.5 kg" or "−1 kg".
    private func signed(_ kg: Double) -> String {
        "\(kg < 0 ? "−" : "+")\(units.formatWeight(kg: abs(kg)))"
    }

    /// e.g. "+6%" or "−12%".
    static func percent(_ fraction: Double) -> String {
        let percent = Int((fraction * 100).rounded())
        return "\(percent < 0 ? "−" : "+")\(abs(percent))%"
    }
}
