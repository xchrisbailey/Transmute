import SwiftUI
import TransmuteCore
import TransmuteUI
import WatchKit

struct WatchSessionView: View {
    @Bindable var session: WatchSession
    let units: Units
    var restHaptics = true
    let onClose: () -> Void

    enum Page: Hashable {
        case controls, now, exercises
    }

    @State private var page = Page.now
    @State private var restEnded = 0
    private let motion = Motion()

    private var snapshot: SessionSnapshot { session.snapshot }

    var body: some View {
        Group {
            if let summary = session.summary {
                WatchSummaryView(session: session, summary: summary, units: units, onDone: onClose)
            } else {
                TabView(selection: $page) {
                    WatchControlsView(session: session) { page = .now }
                        .tag(Page.controls)
                    now
                        .tag(Page.now)
                    WatchExercisesView(snapshot: snapshot)
                        .tag(Page.exercises)
                }
                .tabViewStyle(.page)
            }
        }
        .background(Colors.bg)
        .overlay(alignment: .top) { recordToast }
        .task(id: snapshot.restEndsAt) { await waitForRest() }
        .onChange(of: session.isDiscarded) { _, isDiscarded in
            if isDiscarded { onClose() }
        }
        .confirmationDialog(Text(WatchCopy.bigJump), isPresented: suspiciousBinding, titleVisibility: .visible) {
            Button {
                session.confirmSuspicious()
            } label: {
                Text(WatchCopy.itsRight)
            }
            Button(role: .cancel) {
                session.fixSuspicious()
            } label: {
                Text(WatchCopy.fixIt)
            }
        }
    }

    @ViewBuilder private var now: some View {
        if let end = snapshot.restEndsAt, snapshot.restRemaining(at: .now) != nil {
            WatchRestView(session: session, end: end)
        } else if let ref = snapshot.current {
            WatchSetView(session: session, ref: ref, units: units)
                .id(ref)
        } else {
            VStack(spacing: Space.s3) {
                Text(WatchCopy.allLogged)
                    .bedrockType(.body)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(Colors.text)
                Button {
                    session.perform(.finish(at: .now))
                } label: {
                    Text(WatchCopy.finish)
                        .foregroundStyle(Colors.onPrimary)
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
            }
            .padding(.horizontal, Space.s1)
        }
    }

    /// Waits until the rest ends, telling VoiceOver how much is left on the way, then
    /// taps the wrist, unless that's off, and clears the timer. Runs again whenever the end
    /// moves, so skipping or adding time just restarts the wait.
    private func waitForRest() async {
        guard snapshot.restRemaining(at: .now) != nil, let end = snapshot.restEndsAt else {
            if snapshot.restEndsAt != nil { session.perform(.startRest(seconds: nil, at: .now)) }
            return
        }
        guard await RestAnnouncer.countdown(until: end) else { return }
        if restHaptics { WKInterfaceDevice.current().play(.notification) }
        restEnded += 1
        session.perform(.startRest(seconds: nil, at: .now))
    }

    @ViewBuilder private var recordToast: some View {
        if let record = session.record {
            WatchRecordToast(mark: record.mark, units: units)
                .motionTransition(.move(edge: .top).combined(with: .opacity))
                .task(id: record.id) {
                    WKInterfaceDevice.current().play(.success)
                    try? await Task.sleep(for: .seconds(4))
                    motion.animate(reducedTo: Motion.fade) { session.record = nil }
                }
                .onTapGesture {
                    motion.animate(reducedTo: Motion.fade) { session.record = nil }
                }
        }
    }

    private var suspiciousBinding: Binding<Bool> {
        Binding {
            session.suspicious != nil
        } set: {
            if !$0 { session.suspicious = nil }
        }
    }
}

/// A new personal record. Gold is only ever for this.
struct WatchRecordToast: View {
    let mark: RecordMark
    let units: Units

    var body: some View {
        HStack(spacing: Space.s2) {
            Image(systemName: "medal.fill")
                .foregroundStyle(Colors.reward)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: Space.s0) {
                Text(WatchCopy.newRecord)
                    .bedrockType(.callout)
                    .foregroundStyle(Colors.text)
                Text(verbatim: "\(String(localized: RecordFormat.label(mark, units: units))) · \(value)")
                    .bedrockType(.caption.numeric)
                    .foregroundStyle(Colors.rewardText)
            }
        }
        .padding(.horizontal, Space.s3)
        .padding(.vertical, Space.s2)
        .background(Colors.bgSurface, in: .capsule)
        .overlay(Capsule().strokeBorder(Colors.reward, lineWidth: 1.5))
        .accessibilityElement(children: .combine)
    }

    private var value: String {
        RecordFormat.value(mark, units: units)
    }
}
