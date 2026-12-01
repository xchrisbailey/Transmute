import SwiftData
import SwiftUI
import TransmuteCore
import TransmuteIntelligence
import TransmuteUI

public struct BrewPlanView: View {
    let profile: Profile
    let device: String
    let onKept: (Plan) -> Void

    @State private var session: BrewSession
    @State private var status: IntelligenceStatus
    @State private var saveFailed = false
    @Environment(\.modelContext) private var context
    @Environment(\.health) private var health
    @Query(filter: #Predicate<Plan> { $0.isActive }) private var activePlans: [Plan]

    public init(
        profile: Profile, service: any IntelligenceService, device: String, onKept: @escaping (Plan) -> Void = { _ in }
    ) {
        self.profile = profile
        self.device = device
        self.onKept = onKept
        _session = State(initialValue: BrewSession(brewer: PlanBrewer(service: service)))
        _status = State(initialValue: IntelligenceStatus(service: service))
    }

    private var units: Units {
        Units(profile)
    }

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.s5) {
                switch session.state {
                case .idle, .failed:
                    start
                case .brewing:
                    progress
                case .preview(let plan):
                    PlanPreview(plan: plan, units: units)
                    previewActions
                }
            }
            .padding(Space.s4)
            .frame(maxWidth: 680, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
        .background(Colors.bg)
        .navigationTitle(Text(Copy.brewPlan))
        .task { await status.watch() }
        .alert(Text(Copy.savePlanError), isPresented: $saveFailed) {}
        .sensoryFeedback(.success, trigger: session.state.isPreview)
    }

    private var start: some View {
        VStack(alignment: .leading, spacing: Space.s4) {
            Text(BrewCopy.intro)
                .bedrockType(.body)
                .foregroundStyle(Colors.text)
            profileSummary
            IntelligenceNotice(availability: status.availability)
            if case .failed(let error) = session.state {
                Label {
                    Text(error.message)
                } icon: {
                    Image(systemName: "exclamationmark.triangle")
                }
                .bedrockType(.body)
                .foregroundStyle(Colors.dangerText)
            }
            Button {
                Task { await brew() }
            } label: {
                Text(Copy.brewPlan)
                    .bedrockType(.body)
                    .foregroundStyle(
                        status.availability.canGenerate ? AnyShapeStyle(Colors.onPrimary) : AnyShapeStyle(.secondary)
                    )
                    .frame(maxWidth: .infinity, minHeight: 44)
            }
            .buttonStyle(.borderedProminent)
            .disabled(!status.availability.canGenerate)
            if !activePlans.isEmpty {
                Text(BrewCopy.replacesActive)
                    .bedrockType(.caption)
                    .foregroundStyle(Colors.textMuted)
            }
            Text(BrewCopy.disclaimer)
                .bedrockType(.caption)
                .foregroundStyle(Colors.textMuted)
        }
    }

    private var profileSummary: some View {
        VStack(alignment: .leading, spacing: Space.s2) {
            if !profile.goalText.isEmpty {
                Text(verbatim: profile.goalText)
                    .bedrockType(.title3)
                    .foregroundStyle(Colors.text)
            }
            Text(
                BrewCopy.profileSummary(
                    profile.schedule.daysPerWeek, profile.schedule.sessionMinutes, profile.schedule.weeks)
            )
            .bedrockType(.caption)
            .foregroundStyle(Colors.textMuted)
            NavigationLink {
                ProfileView(profile: profile)
            } label: {
                Text(BrewCopy.editProfile)
                    .bedrockType(.caption)
            }
        }
        .padding(Space.s4)
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardSurface()
    }

    private func brew() async {
        var outside: String?
        if health.isAvailable {
            try? await health.requestAccess(.trainingLoad)
            let week = DateInterval(start: Date.now.addingTimeInterval(-7 * 86_400), end: .now)
            outside = OutsideLoad(await health.otherWorkouts(in: week)).promptDescription
        }
        session.start(TrainingBrief(profile, outsideLoad: outside), units: units.weight)
    }

    private var progress: some View {
        VStack(alignment: .leading, spacing: Space.s4) {
            if let name = session.planName {
                Text(verbatim: name)
                    .bedrockType(.title1)
                    .foregroundStyle(Colors.text)
                    .accessibilityAddTraits(.isHeader)
            }
            if let rationale = session.rationale {
                Text(Copy.whyThisPlan(rationale))
                    .bedrockType(.body)
                    .foregroundStyle(Colors.textMuted)
            }
            if !session.phases.isEmpty {
                PhaseBar(phases: session.phases, weekCount: profile.schedule.weeks)
            }
            ForEach(session.distilled) { day in
                DistilledDayRow(phase: day.phase, focus: day.focus, exercises: day.exercises, isDone: true)
                    .motionTransition(.opacity.combined(with: .move(edge: .bottom)))
            }
            HStack(spacing: Space.s3) {
                ProgressView()
                if let status = session.status {
                    Text(status)
                        .bedrockType(.body)
                        .foregroundStyle(Colors.primaryText)
                }
            }
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.updatesFrequently)
            if !session.streamingExercises.isEmpty {
                DistilledDayRow(phase: nil, focus: nil, exercises: session.streamingExercises, isDone: false)
            }
            Button(role: .cancel) {
                session.cancel()
            } label: {
                Text(ProfileCopy.cancel)
                    .bedrockType(.body)
            }
        }
        .motionAnimation(value: session.distilled)
    }

    private var previewActions: some View {
        VStack(spacing: Space.s3) {
            Button {
                do {
                    if let plan = try session.keep(in: context, device: device) { onKept(plan) }
                } catch {
                    saveFailed = true
                }
            } label: {
                Text(BrewCopy.keep)
                    .bedrockType(.body)
                    .foregroundStyle(Colors.onPrimary)
                    .frame(maxWidth: .infinity, minHeight: 44)
            }
            .buttonStyle(.borderedProminent)
            Button {
                Task { await brew() }
            } label: {
                Text(BrewCopy.brewAgain)
                    .bedrockType(.body)
                    .foregroundStyle(Colors.primaryText)
                    .frame(maxWidth: .infinity, minHeight: 44)
            }
            .buttonStyle(.bordered)
            Text(Copy.brewedOn(device: device))
                .bedrockType(.caption)
                .foregroundStyle(Colors.textMuted)
        }
    }
}

extension BrewSession.State {
    var isPreview: Bool {
        if case .preview = self { return true }
        return false
    }
}

struct DistilledDayRow: View {
    let phase: String?
    let focus: String?
    let exercises: [String]
    let isDone: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s1) {
            if let focus {
                HStack {
                    Image(systemName: isDone ? "checkmark.circle.fill" : "circle.dotted")
                        .foregroundStyle(isDone ? Colors.success : Colors.primary)
                        .accessibilityHidden(true)
                    Text(verbatim: [phase, focus].compactMap { $0 }.joined(separator: " · "))
                        .bedrockType(.title3)
                        .foregroundStyle(Colors.text)
                }
            }
            Text(verbatim: exercises.joined(separator: ", "))
                .bedrockType(.body)
                .foregroundStyle(Colors.textMuted)
        }
        .padding(Space.s4)
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardSurface()
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    let container = SampleData.emptyPreviewContainer()
    let profile = SampleData.profile()
    container.mainContext.insert(profile)
    return NavigationStack {
        BrewPlanView(profile: profile, service: PreviewIntelligenceService(), device: "iPhone")
    }
    .modelContainer(container)
}
