import SwiftUI
import TransmuteUI

struct NumberStepper: View {
    let label: Text
    let unit: String?
    @Binding var value: Double?
    let step: Double
    let range: ClosedRange<Double>
    var fractionDigits = 1

    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var draft = ""
    @FocusState private var isFocused: Bool

    private var stacks: Bool { typeSize.isAccessibilitySize }

    var body: some View {
        Group {
            if stacks {
                VStack(alignment: .leading, spacing: Space.s2) {
                    nameLabel
                    HStack(spacing: Space.s3) { controls }
                }
            } else {
                HStack(spacing: Space.s3) {
                    nameLabel
                        .frame(maxWidth: .infinity, alignment: .leading)
                    controls
                }
            }
        }
        .accessibilityElement(children: .combine)
        .onChange(of: value, initial: true) { _, value in
            if !isFocused { draft = value.map { $0.formatted(numberFormat) } ?? "" }
        }
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: nudge(by: step)
            case .decrement: nudge(by: -step)
            @unknown default: break
            }
        }
    }

    private var nameLabel: some View {
        label
            .bedrockType(.caption)
            .foregroundStyle(Colors.textMuted)
    }

    @ViewBuilder private var controls: some View {
        button("minus", by: -step)
        // Presenting help can end field focus. Keep unfinished numeric text independently
        // of the last parseable model value instead of reconstructing it on dismissal.
        TextField(text: draftBinding) {
            label
        }
        .focused($isFocused)
        .multilineTextAlignment(.center)
        .bedrockType(.title2.numeric)
        .foregroundStyle(Colors.text)
        .frame(minWidth: 64, maxWidth: stacks ? .infinity : 96)
        #if os(iOS)
            .keyboardType(fractionDigits > 0 ? .decimalPad : .numberPad)
        #endif
        if let unit {
            Text(verbatim: unit)
                .bedrockType(.caption)
                .foregroundStyle(Colors.textMuted)
                .accessibilityHidden(true)
        }
        button("plus", by: step)
    }

    private func button(_ symbol: String, by delta: Double) -> some View {
        Button {
            nudge(by: delta)
        } label: {
            Image(systemName: "\(symbol).circle.fill")
                .bedrockType(.title1)
                .frame(minWidth: 44, minHeight: 44)
                .foregroundStyle(Colors.bgMuted, Colors.text)
        }
        .buttonStyle(.borderless)
        .accessibilityHidden(true)
    }

    private func nudge(by delta: Double) {
        let new = (value ?? (delta > 0 ? range.lowerBound : 0)) + (value == nil && delta > 0 ? 0 : delta)
        value = min(max(new, range.lowerBound), range.upperBound)
        draft = value.map { $0.formatted(numberFormat) } ?? ""
    }

    private var numberFormat: FloatingPointFormatStyle<Double> {
        .number.precision(.fractionLength(0...fractionDigits))
    }

    private var draftBinding: Binding<String> {
        Binding(
            get: { draft },
            set: { text in
                draft = text
                if text.isEmpty {
                    value = nil
                } else if let number = try? numberFormat.parseStrategy.parse(text), number.isFinite {
                    value = number
                }
            })
    }
}

extension Double {
    func rounded(toPlaces places: Int) -> Double {
        let scale = pow(10, Double(places))
        return (self * scale).rounded() / scale
    }
}
