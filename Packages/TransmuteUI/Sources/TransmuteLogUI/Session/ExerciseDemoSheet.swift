#if os(iOS)
    import AVFAudio
    import SwiftUI
    import TransmuteCore
    import TransmuteUI
    import WebKit

    struct ExerciseDemoSheet: View {
        let exercise: LoggedExercise
        @State private var demo: SessionDemo
        @State private var player: YouTubeDemoPlayer
        @Environment(\.scenePhase) private var scenePhase
        @Environment(\.dismiss) private var dismiss

        init(workout: Workout, exercise: LoggedExercise, library: ExerciseLibrary) {
            self.exercise = exercise
            let player = YouTubeDemoPlayer()
            _player = State(initialValue: player)
            _demo = State(
                initialValue: SessionDemo(
                    workout: workout, library: library, player: player,
                    openLink: { url, completion in UIApplication.shared.open(url, completionHandler: completion) },
                    copy: { UIPasteboard.general.string = $0 }))
        }

        var body: some View {
            NavigationStack {
                ScrollView {
                    VStack(alignment: .leading, spacing: Space.s4) {
                        if let report = demo.report {
                            reportContent(report)
                        } else {
                            guideContent
                        }
                    }
                    .bedrockType(.body)
                    .padding()
                }
                .background(Colors.bg)
                .navigationTitle(Text(verbatim: demo.name))
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button {
                            demo.dismiss()
                            dismiss()
                        } label: {
                            Text(DemoCopy.close)
                        }
                    }
                }
            }
            .presentationDetents([.large])
            .onAppear {
                if !demo.open(exercise) { dismiss() }
                demo.setSceneActive(scenePhase == .active)
            }
            .onDisappear { demo.dismiss() }
            .onChange(of: scenePhase) { _, phase in demo.setSceneActive(phase == .active) }
            .onReceive(interruptions, perform: interruption)
            .onChange(of: demo.report?.isDescriptionCut == true) { _, cut in
                if cut { AccessibilityNotification.Announcement(String(localized: DemoCopy.reportLimit)).post() }
            }
            .onChange(of: demo.reportFeedback) {
                if let outcome = demo.reportOutcome {
                    AccessibilityNotification.Announcement(String(localized: Self.message(for: outcome))).post()
                }
            }
        }

        @ViewBuilder private var guideContent: some View {
            if let webView = player.webView {
                PlayerSurface(webView: webView)
                    .id(ObjectIdentifier(webView))
                    .frame(minWidth: 200, maxWidth: .infinity)
                    .frame(height: 270)
                    .accessibilityLabel(Text(DemoCopy.player))
            }
            playerControls
            equipmentSection
            Text(DemoCopy.cues)
                .bedrockType(.title3)
                .foregroundStyle(Colors.text)
                .accessibilityAddTraits(.isHeader)
            ForEach(Array(demo.cues.enumerated()), id: \.offset) { _, cue in
                Text(verbatim: cue)
                    .foregroundStyle(Colors.text)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            if demo.viewed != nil {
                Button {
                    demo.beginReport()
                } label: {
                    Text(DemoCopy.report)
                        .foregroundStyle(Colors.primaryText)
                }
                .buttonStyle(.bordered)
                .frame(minHeight: 44)
            }
            if !demo.choices.isEmpty {
                Text(DemoCopy.disclosure)
                    .bedrockType(.caption)
                    .foregroundStyle(Colors.textMuted)
                Link(destination: URL(string: "https://www.youtube.com/t/terms")!) {
                    Text(DemoCopy.terms)
                }
                Link(destination: URL(string: "https://policies.google.com/privacy")!) {
                    Text(DemoCopy.privacy)
                }
            }
        }

        /// The exact text that GitHub or the clipboard would receive, shown before either happens.
        @ViewBuilder private func reportContent(_ report: DemoReport) -> some View {
            Text(DemoCopy.report)
                .bedrockType(.title2)
                .foregroundStyle(Colors.text)
                .accessibilityAddTraits(.isHeader)
            Text(DemoCopy.reportNotice)
                .foregroundStyle(Colors.text)
            Text(DemoCopy.reportDescription)
                .bedrockType(.title3)
                .foregroundStyle(Colors.text)
            TextEditor(text: reportDescription)
                .foregroundStyle(Colors.text)
                .scrollContentBackground(.hidden)
                .frame(minHeight: 100)
                .background {
                    RoundedRectangle(cornerRadius: Radius.sm)
                        .fill(Colors.bgSubtle)
                        .strokeBorder(Colors.borderStrong)
                }
                .accessibilityLabel(Text(DemoCopy.reportDescription))
            if report.isDescriptionCut {
                Text(DemoCopy.reportLimit)
                    .bedrockType(.caption)
                    .foregroundStyle(Colors.textMuted)
            }
            Text(DemoCopy.reportPreview)
                .bedrockType(.title3)
                .foregroundStyle(Colors.text)
                .accessibilityAddTraits(.isHeader)
            Text(verbatim: report.copyText)
                .bedrockType(.caption)
                .foregroundStyle(Colors.textMuted)
                .textSelection(.enabled)
                .frame(maxWidth: .infinity, alignment: .leading)
            if let outcome = demo.reportOutcome {
                Text(Self.message(for: outcome))
                    .bedrockType(.title3)
                    .foregroundStyle(Colors.text)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            reportActions
        }

        @ViewBuilder private var reportActions: some View {
            Button {
                demo.openReport()
            } label: {
                Text(DemoCopy.reportOpen)
                    .primaryButtonLabel()
            }
            .buttonStyle(.borderedProminent)
            .frame(minHeight: 44)
            Button {
                demo.copyReport()
            } label: {
                Text(DemoCopy.reportCopy)
                    .foregroundStyle(Colors.primaryText)
            }
            .buttonStyle(.bordered)
            .frame(minHeight: 44)
            Button {
                demo.closeReport()
            } label: {
                Text(DemoCopy.reportBack)
            }
            .frame(minHeight: 44)
        }

        private static func message(for outcome: SessionDemo.ReportOutcome) -> LocalizedStringResource {
            switch outcome {
            case .githubOpened: DemoCopy.reportOpened
            case .githubFailed: DemoCopy.reportOpenFailed
            case .copied: DemoCopy.reportCopied
            }
        }

        private var reportDescription: Binding<String> {
            Binding(get: { demo.report?.description ?? "" }, set: { demo.setReportDescription($0) })
        }

        private var interruptions: NotificationCenter.Publisher {
            NotificationCenter.default.publisher(for: AVAudioSession.interruptionNotification)
        }

        private func interruption(_ notification: Notification) {
            guard let raw = notification.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt,
                let type = AVAudioSession.InterruptionType(rawValue: raw)
            else { return }
            demo.setInterrupted(type == .began)
        }

        /// Viewing-only: choosing equipment here never reaches the workout.
        @ViewBuilder private var equipmentSection: some View {
            if demo.choices.count > 1 {
                Picker(selection: equipmentSelection) {
                    ForEach(demo.choices, id: \.equipment) { choice in
                        Text(verbatim: DemoCopy.choiceName(choice)).tag(choice.equipment)
                    }
                } label: {
                    Text(DemoCopy.equipment)
                        .bedrockType(.title3)
                        .foregroundStyle(Colors.text)
                }
                .pickerStyle(.menu)
                .frame(minHeight: 44)
                Text(DemoCopy.equipmentNote)
                    .bedrockType(.caption)
                    .foregroundStyle(Colors.textMuted)
            } else if let equipment = demo.selectedEquipment {
                Text(DemoCopy.equipment)
                    .bedrockType(.title3)
                    .foregroundStyle(Colors.text)
                Text(verbatim: DemoCopy.equipmentName(equipment))
                    .foregroundStyle(Colors.text)
            }
            if let equipment = demo.selectedEquipment, demo.association == nil {
                Text(DemoCopy.noMatch(DemoCopy.equipmentName(equipment)))
                    .foregroundStyle(Colors.text)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }

        private var equipmentSelection: Binding<Set<Equipment>> {
            Binding(get: { demo.selectedEquipment ?? [] }, set: { demo.select($0) })
        }

        @ViewBuilder private var playerControls: some View {
            switch demo.phase {
            case .loading:
                ProgressView {
                    Text(DemoCopy.loading)
                        .foregroundStyle(Colors.textMuted)
                }
            case .unavailable, .stoppedForLink:
                Text(demo.phase == .unavailable ? DemoCopy.unavailable : DemoCopy.linkStopped)
                    .foregroundStyle(Colors.text)
                Button {
                    demo.retry()
                } label: {
                    Text(DemoCopy.retry)
                }
            case .ready, .paused:
                Button {
                    demo.play()
                } label: {
                    Text(DemoCopy.play)
                }
                .disabled(scenePhase != .active || player.webView == nil)
            case .playing, .noVideo:
                EmptyView()
            }
        }
    }

    private struct PlayerSurface: UIViewRepresentable {
        let webView: WKWebView

        func makeUIView(context: Context) -> WKWebView { webView }
        func updateUIView(_ uiView: WKWebView, context: Context) {}
    }
#endif
