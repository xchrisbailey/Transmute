#if !os(watchOS)
    import SwiftUI
    import TransmuteCore

    /// Weights here are in the kit's own unit, which can differ from the display unit: plates
    /// are marked in one or the other.
    public struct PlateSetupView: View {
        @Binding var inventory: PlateInventory
        @State private var newPlate: Double?

        public init(inventory: Binding<PlateInventory>) {
            _inventory = inventory
        }

        public var body: some View {
            BrandForm {
                Section {
                    Picker(selection: preset) {
                        ForEach(PlateInventory.Preset.allCases, id: \.self) { preset in
                            Text(preset.label)
                                .bedrockType(.body)
                                .foregroundStyle(Colors.text)
                                .tag(PlateInventory.Preset?.some(preset))
                        }
                    } label: {
                        EmptyView()
                    }
                    .pickerStyle(.inline)
                    .labelsHidden()
                    Picker(selection: system) {
                        Text(PlateCopy.kilograms).tag(UnitSystem.metric)
                        Text(PlateCopy.pounds).tag(UnitSystem.imperial)
                    } label: {
                        Text(PlateCopy.markedIn)
                            .bedrockType(.body)
                            .foregroundStyle(Colors.text)
                    }
                } header: {
                    Text(PlateCopy.presets)
                        .bedrockType(.caption)
                        .foregroundStyle(Colors.textMuted)
                } footer: {
                    Text(PlateCopy.unitNote)
                        .bedrockType(.caption)
                        .foregroundStyle(Colors.textMuted)
                }
                Section {
                    Picker(selection: $inventory.barKind) {
                        ForEach(BarKind.allCases, id: \.self) { kind in
                            Text(kind.label).tag(kind)
                        }
                    } label: {
                        Text(PlateCopy.bar)
                            .bedrockType(.body)
                            .foregroundStyle(Colors.text)
                    }
                    KitWeightField(
                        label: PlateCopy.barWeight, value: kit(\.barKg, set: { $0.setBarKg($1) }), units: units)
                } header: {
                    Text(PlateCopy.bar)
                        .bedrockType(.caption)
                        .foregroundStyle(Colors.textMuted)
                }
                Section {
                    ForEach($inventory.plates) { $plate in
                        plateRow($plate)
                    }
                    .onDelete { inventory.plates.remove(atOffsets: $0) }
                    HStack {
                        KitWeightField(label: PlateCopy.newPlate, value: $newPlate, units: units)
                        Button {
                            addPlate()
                        } label: {
                            Image(systemName: "plus.circle.fill")
                                .frame(minWidth: 44, minHeight: 44)
                                .accessibilityLabel(Text(PlateCopy.addPlate))
                        }
                        .buttonStyle(.borderless)
                        .disabled(!inventory.canAddPair(ofKg: newPlate ?? 0))
                    }
                } header: {
                    Text(PlateCopy.plates)
                        .bedrockType(.caption)
                        .foregroundStyle(Colors.textMuted)
                } footer: {
                    Text(PlateCopy.platesNote)
                        .bedrockType(.caption)
                        .foregroundStyle(Colors.textMuted)
                }
                Section {
                    KitWeightField(
                        label: PlateCopy.dumbbellStep,
                        value: kit(\.dumbbellStepKg, set: { $0.dumbbellStepKg = $1 }), units: units)
                    KitWeightField(
                        label: PlateCopy.heaviestDumbbell,
                        value: kit(\.heaviestDumbbellKg, set: { $0.heaviestDumbbellKg = $1 }), units: units)
                    KitWeightField(
                        label: PlateCopy.machineStep,
                        value: kit(\.machineStepKg, set: { $0.machineStepKg = $1 }), units: units)
                } header: {
                    Text(PlateCopy.steps)
                        .bedrockType(.caption)
                        .foregroundStyle(Colors.textMuted)
                } footer: {
                    Text(PlateCopy.stepsNote)
                        .bedrockType(.caption)
                        .foregroundStyle(Colors.textMuted)
                }
            }
            .navigationTitle(Text(PlateCopy.setup))
        }

        private var units: Units {
            Units(all: inventory.system)
        }

        private func plateRow(_ plate: Binding<PlateInventory.Plate>) -> some View {
            let kg = plate.wrappedValue.kg
            let pairs = plate.wrappedValue.pairs
            let weight = "\(PlateText.weight(inventory.display(kg: kg))) \(units.weightSymbol)"
            return Stepper(value: plate.pairs, in: 0...PlateInventory.mostPairsPerPlate) {
                HStack {
                    Circle()
                        .fill(PlateStyle.color(kg: kg))
                        .frame(width: 14, height: 14)
                        .accessibilityHidden(true)
                    Text(verbatim: weight)
                        .bedrockType(.title3.numeric)
                        .foregroundStyle(Colors.text)
                    Spacer()
                    Text(PlateCopy.pairs(pairs))
                        .bedrockType(.body)
                        .foregroundStyle(Colors.textMuted)
                }
            }
            .accessibilityElement(children: .combine)
            .accessibilityLabel(Text(PlateCopy.plateRow(weight, pairs: pairs)))
        }

        private func addPlate() {
            guard let kg = newPlate, inventory.canAddPair(ofKg: kg) else { return }
            inventory.addPair(ofKg: kg)
            newPlate = nil
        }

        /// Picking a preset keeps the chosen bar.
        private var preset: Binding<PlateInventory.Preset?> {
            Binding {
                inventory.preset
            } set: { preset in
                guard let preset else { return }
                let bar = inventory.barKind
                inventory = PlateInventory(preset, system: inventory.system)
                inventory.barKind = bar
            }
        }

        /// Plates in the other unit are different plates, so switching starts from that unit's
        /// preset.
        private var system: Binding<UnitSystem> {
            Binding {
                inventory.system
            } set: { system in
                guard system != inventory.system else { return }
                let bar = inventory.barKind
                inventory = PlateInventory(inventory.preset ?? .commercialGym, system: system)
                inventory.barKind = bar
            }
        }

        private func kit(
            _ get: KeyPath<PlateInventory, Double>, set: @escaping (inout PlateInventory, Double) -> Void
        ) -> Binding<Double?> {
            Binding {
                inventory[keyPath: get]
            } set: { value in
                if let value, PlateInventory.accepts(kg: value) { set(&inventory, value) }
            }
        }
    }

    /// A weight in the kit's unit, to two decimals so 1.25 kg change plates fit.
    private struct KitWeightField: View {
        let label: LocalizedStringResource
        @Binding var value: Double?
        let units: Units

        var body: some View {
            LabeledContent {
                HStack {
                    TextField(value: display, format: .number.precision(.fractionLength(0...2))) {
                        Text(label)
                            .foregroundStyle(Colors.textSubtle)
                    }
                    .numericEntry()
                    .multilineTextAlignment(.trailing)
                    .bedrockType(.title3.numeric)
                    .foregroundStyle(Colors.text)
                    Text(verbatim: units.weightSymbol)
                        .bedrockType(.body)
                        .foregroundStyle(Colors.textMuted)
                        .accessibilityHidden(true)
                }
            } label: {
                Text(label)
                    .bedrockType(.body)
                    .foregroundStyle(Colors.text)
            }
        }

        private var display: Binding<Double?> {
            Binding {
                value.map { (units.displayWeight(kg: $0) * 100).rounded() / 100 }
            } set: { entered in
                value = entered.map(units.kilograms(fromDisplay:))
            }
        }
    }

    #Preview {
        @Previewable @State var inventory = PlateInventory(.home, system: .imperial)
        NavigationStack {
            PlateSetupView(inventory: $inventory)
        }
        .bedrockRoot()
    }
#endif
