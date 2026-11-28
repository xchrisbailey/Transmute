import Foundation
import Testing

@testable import TransmuteCore

/// The calculator is built on every rounding call, from a kit the setup screen or a restore
/// accepts, so what it costs can't depend on how many rows the kit has or how its weights fall.
struct PlateCalculatorBoundsTests {
    private func kit(
        _ plates: [(kg: Double, pairs: Int)], system: UnitSystem = .metric
    ) -> PlateInventory {
        var inventory = PlateInventory(.commercialGym, system: system)
        inventory.plates = plates.map { .init(kg: system.kilograms(fromDisplay: $0.kg), pairs: $0.pairs) }
        return inventory
    }

    /// The most rows at the most pairs each that the setup screen and a restore accept, closely
    /// spaced realistic weights: every quarter kilogram from 0.25 to 10.
    private var closelySpacedWorstKit: PlateInventory {
        kit((1...PlateInventory.mostPlateRows).map { (kg: Double($0) * 0.25, pairs: PlateInventory.mostPairsPerPlate) })
    }

    /// The same size of kit with weights spread evenly on a log scale from just over a kilogram up
    /// to `heaviestPlausibleKg`, so most reachable sums are far apart and none repeat.
    private var spreadWorstKit: PlateInventory {
        let rows = PlateInventory.mostPlateRows
        return kit(
            (1...rows).map {
                let kg = pow(PlateInventory.heaviestPlausibleKg, Double($0) / Double(rows))
                return (kg: (kg * 100).rounded() / 100, pairs: PlateInventory.mostPairsPerPlate)
            })
    }

    private func exercise(_ inventory: PlateInventory) {
        let clock = ContinuousClock()
        var calculator: PlateCalculator?
        let construction = clock.measure { calculator = PlateCalculator(inventory: inventory) }
        #expect(construction < .seconds(1))
        guard let calculator else { return }
        let targets: [Double] = [20, 60, 101.25, 187.5, 733.3, 1_500, 2_020, 2_500, 50_000, 200_000]
        let solving = clock.measure {
            for target in targets {
                let solution = calculator.solve(kg: target)
                #expect(solution.below.map { $0.totalKg <= target } ?? true)
                #expect(solution.above.map { $0.totalKg >= target } ?? true)
            }
        }
        #expect(solving < .seconds(1))
        #expect(calculator.heaviestKg <= calculator.bar.kg + 2 * PlateCalculator.perSideCeiling)
        // The kit's heaviest loading comes back as plates rather than failing to fill.
        #expect(calculator.solve(kg: 1e6).below?.totalKg == calculator.heaviestKg)
    }

    @Test(.timeLimit(.minutes(1))) func theMostRowsAtTheMostPairsCloselySpacedIsQuick() {
        exercise(closelySpacedWorstKit)
    }

    @Test(.timeLimit(.minutes(1))) func theMostRowsAtTheMostPairsSpreadToTheHeaviestPlausibleWeightIsQuick() {
        exercise(spreadWorstKit)
    }

    @Test(.timeLimit(.minutes(1))) func theWorstKitsInPoundsAreQuick() {
        var inventory = closelySpacedWorstKit
        inventory.system = .imperial
        exercise(inventory)
    }

    /// `LoadableWeight` builds a calculator on every rounding call, so a real kit has to stay cheap.
    @Test(arguments: PlateInventory.Preset.allCases, UnitSystem.allCases)
    func anOrdinaryKitIsCheapToBuild(_ preset: PlateInventory.Preset, _ system: UnitSystem) {
        let inventory = PlateInventory(preset, system: system)
        let clock = ContinuousClock()
        let elapsed = clock.measure {
            for _ in 0..<100 { _ = PlateCalculator(inventory: inventory) }
        }
        #expect(elapsed / 100 < .milliseconds(50))
    }

    @Test func platesThatCouldExceedTheCeilingStopAtIt() throws {
        let calculator = PlateCalculator(inventory: kit([(100, 20), (1, 20)]))
        #expect(PlateCalculator.perSideCeiling == 1_000)
        // Ten of the hundreds fill a side; nothing more fits.
        #expect(calculator.heaviestKg == 20 + 2 * 1_000)
        let exact = try #require(calculator.solve(kg: 2_020).exact)
        #expect(exact.perSide == Array(repeating: 100, count: 10))
        #expect(calculator.solve(kg: 2_021).above == nil)
        // A weight that is only reachable above the ceiling is not reachable.
        let beyond = calculator.solve(kg: 5_000)
        #expect(beyond.exact == nil)
        #expect(beyond.above == nil)
        #expect(beyond.below?.total == 2_020)
        #expect(beyond.nearest?.total == 2_020)
    }

    @Test func aCountThatWouldOverflowStopsAtTheCeiling() {
        let calculator = PlateCalculator(inventory: kit([(25, Int.max), (10, Int.max)]))
        #expect(calculator.heaviestKg == 20 + 2 * 1_000)
        #expect(calculator.solve(kg: 120).exact?.perSide == [25, 25])
        #expect(calculator.solve(kg: 3_000).above == nil)
    }

    @Test func rowsOfOneWeightWithCountsThatWouldOverflowStopAtTheCeiling() {
        let calculator = PlateCalculator(inventory: kit([(25, Int.max), (25, Int.max)]))
        #expect(calculator.heaviestKg == 20 + 2 * 1_000)
    }

    @Test func aPlateHeavierThanTheCeilingIsNeverLoaded() {
        let calculator = PlateCalculator(inventory: kit([(1_500, 1), (20, 1)]))
        #expect(calculator.heaviestKg == 20 + 2 * 20)
        #expect(calculator.solve(kg: 3_020).above == nil)
    }

    @Test func theCeilingIsInTheKitsOwnUnit() throws {
        let calculator = PlateCalculator(inventory: kit([(600, 2), (45, 20)], system: .imperial))
        // 600 lb on a side fits once; 1,200 would be past a thousand pounds.
        let heaviest = try #require(calculator.solve(kg: 1e6).below)
        #expect(heaviest.perSide == [600] + Array(repeating: 45, count: 8))
        #expect(heaviest.total == 45 + 2 * 960)
        #expect(calculator.solve(kg: UnitSystem.imperial.kilograms(fromDisplay: 45 + 2 * 1_000)).exact == nil)
    }

    /// The greedy rule as it was written before the ceiling: heaviest first, backing off one plate
    /// at a time. The loadings for every reachable target must still match it.
    private func reference(_ target: Int, plates: [(weight: Int, pairs: Int)], from index: Int = 0) -> [Int]? {
        if target == 0 { return Array(repeating: 0, count: plates.count - index) }
        guard index < plates.count else { return nil }
        for count in stride(from: min(plates[index].pairs, target / plates[index].weight), through: 0, by: -1) {
            if let rest = reference(target - count * plates[index].weight, plates: plates, from: index + 1) {
                return [count] + rest
            }
        }
        return nil
    }

    @Test(arguments: [
        [(25.0, 1), (15.0, 2)],
        [(20.0, 2), (15.0, 1), (10.0, 3), (2.5, 2)],
        [(25.0, 2), (10.0, 1), (7.5, 2), (5.0, 3), (1.25, 4)],
        [(30.0, 3), (20.0, 2), (12.5, 1), (6.25, 2)],
    ])
    func realKitsLoadAsTheGreedyRuleWithBackOffSays(_ plates: [(Double, Int)]) throws {
        let inventory = kit(plates.map { (kg: $0.0, pairs: $0.1) })
        let calculator = PlateCalculator(inventory: inventory)
        let hundredths = plates.map { (weight: Int(($0.0 * 100).rounded()), pairs: $0.1) }
        let bar = inventory.bar.kg
        var checked = 0
        defer { #expect(checked > 3) }
        for perSide in stride(from: 0, through: 12_000, by: 25) {
            guard let counts = reference(perSide, plates: hundredths) else { continue }
            let expected = zip(plates, counts).flatMap { Array(repeating: $0.0, count: $1) }
            let loading = try #require(calculator.solve(kg: bar + 2 * Double(perSide) / 100).exact)
            #expect(loading.perSide == expected)
            checked += 1
        }
    }
}
