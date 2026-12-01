#if !os(watchOS)
    import SwiftData
    import SwiftUI
    import TransmuteCore

    /// First launch: collects what a plan needs in a few short steps, then saves the profile
    /// and hands off to brewing. Only the body step blocks; the rest can be skipped.
    ///
    /// `notice` sits on the welcome step, for anything the person should know first, such as
    /// Apple Intelligence being off.
    public struct OnboardingFlow<Notice: View>: View {
        let notice: Notice
        let onFinish: (_ profile: Profile, _ brewNow: Bool) -> Void

        @Environment(\.modelContext) private var context
        @Environment(\.health) var health
        @State var draft = ProfileDraft()
        @State var settings = OnboardingSettings()
        @State var step = Step.welcome
        @State var healthResult: LocalizedStringResource?
        @AccessibilityFocusState private var titleFocused: Bool

        public init(
            @ViewBuilder notice: () -> Notice = { EmptyView() },
            onFinish: @escaping (_ profile: Profile, _ brewNow: Bool) -> Void
        ) {
            self.notice = notice()
            self.onFinish = onFinish
        }

        enum Step: Int, CaseIterable {
            case welcome, body, experience, goals, sport, schedule, equipment, limitations, ready

            var title: LocalizedStringResource? {
                switch self {
                case .welcome, .ready: nil
                case .body: ProfileCopy.bodyTitle
                case .experience: ProfileCopy.experienceTitle
                case .goals: ProfileCopy.goalsTitle
                case .sport: ProfileCopy.sportTitle
                case .schedule: ProfileCopy.scheduleTitle
                case .equipment: ProfileCopy.equipmentTitle
                case .limitations: ProfileCopy.limitationsTitle
                }
            }

            /// Steps that can be skipped, keeping their defaults.
            var isSkippable: Bool {
                ![.welcome, .body, .ready].contains(self)
            }
        }

        var steps: [Step] {
            Step.allCases.filter { $0 != .sport || draft.suggestsSport }
        }

        public var body: some View {
            VStack(spacing: 0) {
                if step != .welcome, step != .ready {
                    header
                }
                content
                    .frame(maxWidth: 640, maxHeight: .infinity)
                if step != .welcome, step != .ready {
                    footer
                }
            }
            .frame(maxWidth: .infinity)
            .background(Colors.bg)
            .motionAnimation(value: step)
        }

        private var header: some View {
            VStack(alignment: .leading, spacing: Space.s2) {
                ProgressView(value: Double(position), total: Double(steps.count - 2))
                    .accessibilityHidden(true)
                if let title = step.title {
                    Text(title)
                        .bedrockType(.title1)
                        .foregroundStyle(Colors.text)
                        .accessibilityAddTraits(.isHeader)
                        .accessibilityValue(Text(ProfileCopy.step(position, steps.count - 2)))
                        .accessibilityFocused($titleFocused)
                }
            }
            .padding(Space.s4)
            .frame(maxWidth: 640, alignment: .leading)
        }

        private var position: Int {
            (steps.firstIndex(of: step) ?? 0)
        }

        @ViewBuilder private var content: some View {
            switch step {
            case .welcome: welcome
            case .ready: ready
            case .body:
                BrandForm { BodySection(draft: $draft, units: units, unitSystem: unitSystem) }
            case .experience: BrandForm { ExperienceSection(draft: $draft, units: units) }
            case .goals: BrandForm { GoalSection(draft: $draft) }
            case .sport: BrandForm { SportSection(draft: $draft) }
            case .schedule: BrandForm { ScheduleSection(draft: $draft) }
            case .equipment: BrandForm { EquipmentSection(draft: $draft, kit: kit) }
            case .limitations: BrandForm { LimitationsSection(draft: $draft) }
            }
        }

        private var units: Units {
            settings.units()
        }

        private var unitSystem: Binding<UnitSystem> {
            Binding {
                units.weight
            } set: {
                settings.select($0)
            }
        }

        private var kit: EquipmentSection.Kit {
            .barWeight(
                Binding {
                    settings.barKg
                } set: {
                    settings.barKg = $0 ?? 20
                }, units)
        }

        private var footer: some View {
            HStack {
                Button {
                    go(to: previous)
                } label: {
                    Text(ProfileCopy.back)
                        .bedrockType(.body)
                        .frame(minHeight: 44)
                }
                Spacer()
                if step.isSkippable {
                    Button {
                        skip()
                    } label: {
                        Text(ProfileCopy.skip)
                            .bedrockType(.body)
                            .frame(minHeight: 44)
                    }
                }
                Button {
                    go(to: next)
                } label: {
                    Text(ProfileCopy.continueButton)
                        .bedrockType(.body)
                        .foregroundStyle(canContinue ? AnyShapeStyle(Colors.onPrimary) : AnyShapeStyle(.secondary))
                        .frame(minWidth: 88, minHeight: 44)
                }
                .buttonStyle(.borderedProminent)
                .disabled(!canContinue)
            }
            .padding(Space.s4)
            .frame(maxWidth: 640)
        }

        var canContinue: Bool {
            switch step {
            case .body: draft.bodyIssues.isEmpty
            case .schedule: draft.scheduleIssues.isEmpty
            default: true
            }
        }

        private var next: Step {
            let index = steps.firstIndex(of: step) ?? 0
            return steps[min(index + 1, steps.count - 1)]
        }

        var previous: Step {
            let index = steps.firstIndex(of: step) ?? 0
            return steps[max(index - 1, 0)]
        }

        private func skip() {
            let defaults = ProfileDraft()
            switch step {
            case .experience:
                draft.experience = defaults.experience
                draft.knownLifts = []
            case .goals:
                break
            case .sport:
                draft.sport = ""
            case .schedule:
                draft.schedule = defaults.schedule
            case .equipment:
                draft.equipment = defaults.equipment
            case .limitations:
                break
            case .welcome, .body, .ready:
                break
            }
            go(to: next)
        }

        func go(to step: Step) {
            self.step = step
            titleFocused = true
        }

        func prefillFromHealth() async {
            try? await health.requestAccess(.profile)
            let metrics = await health.bodyMetrics()
            draft.prefill(from: metrics)
            healthResult = metrics.isEmpty ? ProfileCopy.healthEmpty : ProfileCopy.healthFilled
        }

        func finish(brewNow: Bool) {
            let profile = Profile()
            context.insert(profile)
            draft.apply(to: profile)
            settings.apply(to: profile)
            try? context.save()
            onFinish(profile, brewNow)
        }
    }

    extension OnboardingFlow {
        var welcome: some View {
            ScrollView {
                VStack(spacing: Space.s5) {
                    Image("Mark")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 96, height: 96)
                        .accessibilityHidden(true)
                    Text(verbatim: "Transmute")
                        .bedrockType(.title1)
                        .foregroundStyle(Colors.text)
                        .accessibilityAddTraits(.isHeader)
                    Text(ProfileCopy.welcome)
                        .bedrockType(.body)
                        .multilineTextAlignment(.center)
                        .foregroundStyle(Colors.textMuted)
                    notice
                    if health.isAvailable {
                        VStack(spacing: Space.s3) {
                            Text(ProfileCopy.healthPrefill)
                                .bedrockType(.body)
                                .foregroundStyle(Colors.text)
                                .multilineTextAlignment(.center)
                            Button {
                                Task { await prefillFromHealth() }
                            } label: {
                                Label {
                                    Text(ProfileCopy.useHealth)
                                        .bedrockType(.body)
                                        .foregroundStyle(Colors.primaryText)
                                } icon: {
                                    Image(systemName: "heart.fill")
                                }
                            }
                            .buttonStyle(.bordered)
                            if let healthResult {
                                Text(healthResult)
                                    .bedrockType(.caption)
                                    .foregroundStyle(Colors.textMuted)
                            }
                        }
                        .padding(Space.s4)
                        .cardSurface()
                    }
                    Button {
                        go(to: .body)
                    } label: {
                        Text(ProfileCopy.getStarted)
                            .bedrockType(.body)
                            .foregroundStyle(Colors.onPrimary)
                            .frame(maxWidth: .infinity, minHeight: 44)
                    }
                    .buttonStyle(.borderedProminent)
                }
                .padding(Space.s6)
                .frame(maxWidth: 520)
                .frame(maxWidth: .infinity)
            }
        }

        var ready: some View {
            ScrollView {
                VStack(spacing: Space.s5) {
                    Image("Mark")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 72, height: 72)
                        .accessibilityHidden(true)
                    Text(ProfileCopy.readyTitle)
                        .bedrockType(.title1)
                        .foregroundStyle(Colors.text)
                        .accessibilityAddTraits(.isHeader)
                    Text(ProfileCopy.readyBody)
                        .bedrockType(.body)
                        .multilineTextAlignment(.center)
                        .foregroundStyle(Colors.textMuted)
                    Button {
                        finish(brewNow: true)
                    } label: {
                        Text(Copy.brewPlan)
                            .bedrockType(.body)
                            .foregroundStyle(Colors.onPrimary)
                            .frame(maxWidth: .infinity, minHeight: 44)
                    }
                    .buttonStyle(.borderedProminent)
                    Button {
                        finish(brewNow: false)
                    } label: {
                        Text(ProfileCopy.later)
                            .bedrockType(.body)
                    }
                    Button {
                        go(to: previous)
                    } label: {
                        Text(ProfileCopy.back)
                            .bedrockType(.body)
                    }
                    .buttonStyle(.borderless)
                }
                .padding(Space.s6)
                .frame(maxWidth: 520)
                .frame(maxWidth: .infinity)
            }
        }
    }

    #Preview {
        OnboardingFlow { _, _ in }
            .modelContainer(SampleData.emptyPreviewContainer())
            .bedrockRoot()
    }
#endif
