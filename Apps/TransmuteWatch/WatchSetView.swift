import SwiftUI
import TransmuteCore
import TransmuteUI

struct WatchSetView: View {
    let session: WatchSession
    let ref: SetRef
    let units: Units

    @State private var values = SetValues()
    @State private var focus = SetField.weight
    @State private var crown = 0.0
    @Environment(\.isLuminanceReduced) private var isLuminanceReduced

    private var exercise: SessionSnapshot.Exercise? {
        session.snapshot.exercise(at: ref)
    }

    private var set: SessionSnapshot.Set? {
        session.snapshot.set(at: ref)
    }

    private var dial: SetDial {
        let known = session.library.exercise(id: exercise?.exerciseID ?? "")
        return SetDial(
            tracking: exercise?.tracking ?? known?.tracking ?? .weightReps, equipment: known?.allEquipment ?? [],
            units: units)
    }

    /// The crown's binding writes only when the wearer turns it; `select` sets `crown` directly,
    /// and a value equal to that write is not a turn.
    private var turn: Binding<Double> {
        Binding(
            get: { crown },
            set: { turned in
                guard turned != crown else { return }
                crown = turned
                values = dial.setting(focus, to: turned, in: values)
            })
    }

    private var range: ClosedRange<Double> {
        dial.range(for: focus)
    }

    var body: some View {
        VStack(spacing: Space.s1) {
            Text(verbatim: exercise?.name ?? "")
                .bedrockType(.callout)
                .foregroundStyle(Colors.text)
                .lineLimit(2)
                .multilineTextAlignment(.center)
                .accessibilityAddTraits(.isHeader)
            HStack(spacing: Space.s2) {
                Text(position)
                    .bedrockType(.caption)
                    .foregroundStyle(Colors.textMuted)
                WatchHeartRate(bpm: session.live.heartRate)
            }
            Spacer(minLength: 0)
            HStack(alignment: .firstTextBaseline, spacing: Space.s3) {
                ForEach(Array(dial.fields.enumerated()), id: \.element) { index, field in
                    number(field, isBig: index == 0)
                }
            }
            .layoutPriority(1)
            Spacer(minLength: 0)
            Button {
                session.perform(.logSet(ref, values, at: .now))
            } label: {
                Label {
                    Text(Copy.logSet)
                } icon: {
                    Image(systemName: "checkmark")
                }
                .foregroundStyle(Colors.onPrimary)
                .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .disabled(isLuminanceReduced)
        }
        .padding(.horizontal, Space.s1)
        .focusable()
        .digitalCrownRotation(
            turn, from: range.lowerBound, through: range.upperBound, by: dial.step(for: focus, in: values),
            sensitivity: .medium, isContinuous: false, isHapticFeedbackEnabled: true
        )
        .onAppear {
            values = set.map(SetValues.init) ?? SetValues()
            select(dial.fields.first ?? .weight)
        }
    }

    private var position: LocalizedStringResource {
        if set?.isWarmUp == true { return WatchCopy.warmUp }
        let working = exercise?.sets.filter { !$0.isWarmUp } ?? []
        let number = (working.firstIndex { $0.order == ref.setOrder } ?? 0) + 1
        return WatchCopy.setOf(number, of: max(working.count, 1))
    }

    private func select(_ field: SetField) {
        focus = field
        crown = dial.value(of: field, in: values)
    }

    /// One number with its unit underneath. The first is the screen's big number; the second
    /// is in the "now" colour. The one the crown turns is marked with an arrow, not just by colour.
    private func number(_ field: SetField, isBig: Bool) -> some View {
        VStack(spacing: Space.s0) {
            Text(verbatim: dial.text(for: field, in: values))
                .bedrockType(isBig ? .hero.numeric : .display.numeric)
                .foregroundStyle(isBig ? Colors.text : Colors.accentText)
                .lineLimit(1)
                .minimumScaleFactor(0.4)
                .fixedSize(horizontal: false, vertical: true)
                .motionContentTransition(.numericText())
            HStack(spacing: Space.s1) {
                if focus == field, dial.fields.count > 1 {
                    Image(systemName: "chevron.up.chevron.down")
                        .imageScale(.small)
                }
                Text(unit(of: field))
            }
            .bedrockType(.caption)
            .foregroundStyle(Colors.textMuted)
        }
        .contentShape(.rect)
        .onTapGesture { select(field) }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(label(of: field)))
        .accessibilityValue(Text(verbatim: spoken(field)))
        .accessibilityHint(Text(WatchCopy.crownHint))
        .accessibilityAddTraits(focus == field ? .isSelected : [])
        .accessibilityAdjustableAction { direction in
            values = dial.adjusting(field, by: direction == .increment ? 1 : -1, in: values)
            select(field)
        }
    }

    private func unit(of field: SetField) -> String {
        switch field {
        case .weight: units.weightSymbol
        case .reps: String(localized: WatchCopy.reps).lowercased()
        case .seconds: String(localized: WatchCopy.time).lowercased()
        case .meters: String(localized: WatchCopy.distance).lowercased()
        }
    }

    private func label(of field: SetField) -> LocalizedStringResource {
        switch field {
        case .weight: WatchCopy.weight
        case .reps: WatchCopy.reps
        case .seconds: WatchCopy.time
        case .meters: WatchCopy.distance
        }
    }

    private func spoken(_ field: SetField) -> String {
        guard field == .weight, let kg = values.weightKg else { return dial.text(for: field, in: values) }
        let unit: UnitMass = units.weight == .metric ? .kilograms : .pounds
        let shown = (units.displayWeight(kg: kg) * 2).rounded() / 2
        return Measurement(value: shown, unit: unit)
            .formatted(.measurement(width: .wide, usage: .asProvided).locale(units.locale))
    }
}
