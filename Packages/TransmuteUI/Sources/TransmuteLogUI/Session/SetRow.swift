import SwiftData
import SwiftUI
import TransmuteCore
import TransmuteUI

enum SetColumn: CaseIterable {
    case weight, reps, distance, time, rounds

    static func columns(for tracking: TrackingType) -> [SetColumn] {
        switch tracking {
        case .weightReps: [.weight, .reps]
        case .reps: [.reps]
        case .time: [.time]
        case .distanceTime: [.distance, .time]
        case .intervals: [.rounds, .time]
        }
    }

    func title(units: Units) -> Text {
        switch self {
        case .weight: Text(verbatim: units.weightSymbol)
        case .reps: Text(LogCopy.reps)
        case .distance: Text(LogCopy.distance)
        case .time: Text(LogCopy.time)
        case .rounds: Text(LogCopy.rounds)
        }
    }

    var name: LocalizedStringResource {
        switch self {
        case .weight: LogCopy.weight
        case .reps: LogCopy.reps
        case .distance: LogCopy.distance
        case .time: LogCopy.time
        case .rounds: LogCopy.rounds
        }
    }

    /// The column's value for a set, or a dash when it's empty.
    func value(of set: LoggedSet, units: Units) -> String {
        let dash = "–"
        switch self {
        case .weight:
            return set.weightKg.map { Self.number(units.displayWeight(kg: $0)) } ?? dash
        case .reps:
            return set.reps.map(String.init) ?? dash
        case .distance:
            return set.meters.map { units.formatDistance(meters: $0) } ?? dash
        case .time:
            return set.seconds.map { Units.clock(seconds: $0) } ?? dash
        case .rounds:
            return set.rounds.map(String.init) ?? dash
        }
    }

    /// e.g. 102.5 or 225, rounded to the half unit like everywhere else.
    static func number(_ value: Double) -> String {
        ((value * 2).rounded() / 2).formatted(.number.precision(.fractionLength(0...1)))
    }
}

struct SetTableHeader: View {
    let tracking: TrackingType
    let units: Units

    var body: some View {
        HStack {
            Text(LogCopy.set)
                .frame(width: 44, alignment: .leading)
            ForEach(SetColumn.columns(for: tracking), id: \.self) { column in
                column.title(units: units)
                    .frame(maxWidth: .infinity)
            }
            Image(systemName: "checkmark")
                .frame(width: 44)
        }
        .bedrockType(.caption)
        .foregroundStyle(Colors.textMuted)
        .accessibilityHidden(true)
    }
}

struct SetRow: View {
    @Bindable var set: LoggedSet
    let number: Int
    let total: Int
    let tracking: TrackingType
    let equipment: Set<Equipment>
    let units: Units
    let plates: PlateInventory?
    let isCurrent: Bool
    let isEditing: Bool
    let onTap: () -> Void
    let onToggle: () -> Void
    let onNote: () -> Void
    let onRemove: () -> Void

    @Environment(\.dynamicTypeSize) private var typeSize

    private var stacks: Bool { typeSize.isAccessibilitySize }

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s3) {
            figures
                .contentShape(.rect)
                .onTapGesture(perform: onTap)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(accessibilityLabel)
                .accessibilityInputLabels([Text(voiceControlName), accessibilityLabel])
                .accessibilityValue(Text(set.isCompleted ? LogCopy.logged : LogCopy.notLogged))
                .accessibilityHint(isCurrent ? Text(LogCopy.current) : Text(verbatim: ""))
                .accessibilityAction(named: Text(set.isCompleted ? LogCopy.undoSet : Copy.logSet), onToggle)
                .accessibilityAction(named: Text(LogCopy.notes), onNote)
                .accessibilityAction(.default, onTap)

            if !set.notes.isEmpty {
                Text(verbatim: set.notes)
                    .bedrockType(.callout)
                    .foregroundStyle(Colors.textMuted)
            }
            if isEditing && !set.isCompleted {
                SetEditor(
                    set: set, tracking: tracking, equipment: equipment, units: units, plates: plates,
                    onDone: onToggle)
                if stacks {
                    VStack(alignment: .leading) {
                        noteButton
                        removeButton
                    }
                    .buttonStyle(.borderless)
                    .bedrockType(.callout)
                } else {
                    HStack {
                        noteButton
                        Spacer()
                        removeButton
                    }
                    .buttonStyle(.borderless)
                    .bedrockType(.callout)
                }
            }
        }
        .padding(.vertical, Space.s1)
        .listRowBackground(background)
    }

    private var figures: some View {
        VStack(alignment: .leading, spacing: Space.s2) {
            if stacks {
                stackedFigures
            } else {
                tabularFigures
            }
            if set.holdsRecord {
                recordLine
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var tabularFigures: some View {
        HStack {
            Text(verbatim: set.isWarmUp ? "W" : "\(number)")
                .bedrockType(.title3.numeric)
                .foregroundStyle(Colors.textMuted)
                .frame(width: 44, alignment: .leading)
            ForEach(SetColumn.columns(for: tracking), id: \.self) { column in
                Text(verbatim: column.value(of: set, units: units))
                    .bedrockType(.title2.numeric)
                    .foregroundStyle(Colors.text)
                    .frame(maxWidth: .infinity)
            }
            checkButton
        }
    }

    private var stackedFigures: some View {
        VStack(alignment: .leading, spacing: Space.s2) {
            HStack {
                Text(voiceControlName)
                    .bedrockType(.title3.numeric)
                    .foregroundStyle(Colors.textMuted)
                Spacer(minLength: Space.s2)
                checkButton
            }
            ForEach(SetColumn.columns(for: tracking), id: \.self) { column in
                VStack(alignment: .leading, spacing: 0) {
                    Text(column.name)
                        .bedrockType(.caption)
                        .foregroundStyle(Colors.textMuted)
                    Text(verbatim: stackedValue(of: column))
                        .bedrockType(.title2.numeric)
                        .foregroundStyle(Colors.text)
                }
            }
        }
    }

    /// The load carries its unit, since the header that held it is gone.
    private func stackedValue(of column: SetColumn) -> String {
        let value = column.value(of: set, units: units)
        guard column == .weight, set.weightKg != nil else { return value }
        return "\(value) \(units.weightSymbol)"
    }

    private var recordLine: some View {
        HStack(alignment: .firstTextBaseline, spacing: Space.s2) {
            Image(systemName: "medal.fill")
                .foregroundStyle(Colors.reward)
            Text(
                verbatim: set.recordMarks.map { String(localized: RecordFormat.label($0, units: units)) }
                    .joined(separator: " · ")
            )
            .foregroundStyle(Colors.rewardText)
        }
        .bedrockType(.caption)
    }

    private var noteButton: some View {
        Button(action: onNote) {
            Label {
                Text(LogCopy.notes)
            } icon: {
                Image(systemName: "note.text")
            }
        }
    }

    private var removeButton: some View {
        Button(role: .destructive, action: onRemove) {
            Label {
                Text(LogCopy.removeSet)
                    .foregroundStyle(Colors.dangerText)
            } icon: {
                Image(systemName: "minus.circle")
                    .foregroundStyle(Colors.danger)
            }
        }
    }

    private var checkButton: some View {
        Button(action: onToggle) {
            Image(systemName: set.isCompleted ? "checkmark.circle.fill" : "circle")
                .bedrockType(.title2)
                .foregroundStyle(set.isCompleted ? Colors.success : Colors.textMuted)
                .frame(minWidth: 44, minHeight: 44)
        }
        .buttonStyle(.borderless)
        .sensoryFeedback(.impact(weight: .light), trigger: set.isCompleted)
        .accessibilityHidden(true)
    }

    @ViewBuilder private var background: some View {
        if set.isCompleted {
            Colors.successSubtle
        } else if isCurrent {
            RoundedRectangle(cornerRadius: Radius.md)
                .strokeBorder(Colors.accent, lineWidth: 2)
                .background(Colors.bgSurface)
        } else {
            Colors.bgSurface
        }
    }

    private var accessibilityLabel: Text {
        let values = SetColumn.columns(for: tracking).map { column in
            switch column {
            case .weight: set.weightKg.map { units.formatWeight(kg: $0) } ?? ""
            case .reps: set.reps.map { String(localized: LogCopy.repsCount($0)) } ?? ""
            default: column.value(of: set, units: units)
            }
        }
        let prefix =
            set.isWarmUp ? String(localized: LogCopy.warmUp) : String(localized: LogCopy.setOf(number, of: total))
        let record = set.holdsRecord ? [String(localized: LogCopy.personalRecord)] : []
        return Text(verbatim: ([prefix] + values.filter { !$0.isEmpty } + record).joined(separator: ", "))
    }

    /// "Set 3" or "Warm-up 1": what someone says to tap the row, and what the stacked row shows.
    private var voiceControlName: LocalizedStringResource {
        self.set.isWarmUp ? LogCopy.warmUpNumber(set.warmUpNumber ?? number) : LogCopy.setNumber(number)
    }
}
