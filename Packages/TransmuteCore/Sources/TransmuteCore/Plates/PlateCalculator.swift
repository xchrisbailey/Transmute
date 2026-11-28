import Foundation

public struct PlateLoading: Hashable, Sendable {
    public let system: UnitSystem
    public let bar: PlateInventory.Bar
    /// One side's plates, heaviest first (nearest the collar), in the kit's unit, so a 2.5 lb
    /// plate reads 2.5.
    public let perSide: [Double]
    /// Bar plus both sides, in the kit's unit.
    public let total: Double

    /// Bar plus both sides, in kilograms.
    public var totalKg: Double {
        system.kilograms(fromDisplay: total)
    }

    public var isBarOnly: Bool {
        perSide.isEmpty
    }
}

/// What the calculator found for a target: the exact loading, or the nearest either side.
public struct PlateSolution: Hashable, Sendable {
    public let targetKg: Double
    /// `nil` when the target can't be made with this bar and these plates.
    public let exact: PlateLoading?
    /// The heaviest loading under the target. `nil` when the target is lighter than the bar.
    public let below: PlateLoading?
    /// The lightest loading over the target. `nil` when the target is more than the plates make.
    public let above: PlateLoading?

    public var isExact: Bool {
        exact != nil
    }

    /// The exact loading, else the closer of below and above, preferring below on a tie.
    public var nearest: PlateLoading? {
        if let exact { return exact }
        guard let below, let above else { return below ?? above }
        return abs(above.totalKg - targetKg) < abs(targetKg - below.totalKg) ? above : below
    }
}

/// Fills each side greedily from the heaviest plate down, as anyone loading a bar would,
/// respecting how many pairs there are. When greedy runs out (say 15 + 15 when there's one
/// pair of 25s), it backs off the heavier plates until it fits. When the weight can't be made
/// at all, it gives the nearest loadable weights below and above.
///
/// A side never carries more than `perSideCeiling`, so what building one costs depends on the
/// number of plate rows and not on how their weights fall. A weight that only a heavier side
/// would make counts as one the plates can't make.
public struct PlateCalculator: Sendable {
    /// The most one side may carry, in the kit's own unit: 1,000 kg or 1,000 lb. No lift needs
    /// more, and it keeps a kit of 40 rows at 100,000 kg a plate (which the setup screen and a
    /// restore accept) from costing more than a kit of ten.
    public static let perSideCeiling = 1_000.0

    public let inventory: PlateInventory
    public let bar: PlateInventory.Bar
    /// The rows that can go on a side at all, heaviest first, with the pairs that fit under the
    /// ceiling.
    private let plates: [(weight: Hundredths, pairs: Int)]
    /// `sums[index]` holds every per-side weight the rows from `index` down make, so `sums[0]` is
    /// everything the kit makes and the rest tell the greedy fill whether what is left can be made.
    private let sums: [ReachableSums]

    /// - Parameter bar: The bar to load; the inventory's chosen bar when `nil`.
    public init(inventory: PlateInventory, bar: BarKind? = nil) {
        self.inventory = inventory
        self.bar = inventory.bar(bar ?? inventory.barKind)
        let ceiling = Int((Self.perSideCeiling * 100).rounded())
        var merged: [Hundredths: Int] = [:]
        for plate in inventory.plates where plate.pairs > 0 {
            let weight = Hundredths(kg: plate.kg, in: inventory.system)
            guard weight > .zero, weight.count <= ceiling else { continue }
            // No count past the ceiling fits, and clamping each row keeps the sum from overflowing.
            let fits = ceiling / weight.count
            merged[weight] = min(merged[weight, default: 0] + min(plate.pairs, fits), fits)
        }
        plates = merged.sorted { $0.key > $1.key }.map { (weight: $0.key, pairs: $0.value) }
        // The set needs room for no more than the plates make.
        let heaviest = plates.reduce(0) { $0 + $1.pairs * $1.weight.count }
        var sums = [ReachableSums(upTo: min(ceiling, heaviest))]
        for plate in plates.reversed() {
            var next = sums[0]
            // Binary splitting: chunks of 1, 2, 4... and the remainder, each used or not.
            var left = plate.pairs
            var chunk = 1
            while left > 0 {
                let take = min(chunk, left)
                next.formUnion(shiftedBy: take * plate.weight.count)
                left -= take
                chunk *= 2
            }
            sums.insert(next, at: 0)
        }
        self.sums = sums
    }

    /// The loading for a target weight in kilograms.
    public func solve(kg targetKg: Double) -> PlateSolution {
        let needed = (Hundredths(kg: targetKg, in: inventory.system) - barWeight).count
        // Both sides carry the same, so the plates make up half of what is needed each.
        let exact = needed >= 0 && needed.isMultiple(of: 2) && sums[0].contains(needed / 2)
        let below = needed >= 1 ? sums[0].last(atOrBelow: (needed - 1) / 2) : nil
        // The least side whose pair is over the target; any side is over a target under the bar.
        let above = sums[0].first(atOrAbove: needed >= 0 ? needed / 2 + 1 : 0)
        return PlateSolution(
            targetKg: targetKg,
            exact: exact ? loading(perSide: Hundredths(count: needed / 2)) : nil,
            below: below.map { loading(perSide: Hundredths(count: $0)) },
            above: above.map { loading(perSide: Hundredths(count: $0)) })
    }

    /// The nearest loadable weight in kilograms; never less than the bar.
    public func nearestKg(_ targetKg: Double) -> Double {
        solve(kg: targetKg).nearest?.totalKg ?? bar.kg
    }

    /// The heaviest weight the plates make on this bar, in kilograms; at most the bar and two
    /// sides of `perSideCeiling`.
    public var heaviestKg: Double {
        loading(perSide: Hundredths(count: sums[0].last ?? 0)).totalKg
    }

    private var barWeight: Hundredths {
        Hundredths(kg: bar.kg, in: inventory.system)
    }

    /// The plates for a per-side total that's known to be reachable.
    private func loading(perSide sum: Hundredths) -> PlateLoading {
        let counts = fill(sum)
        var side: [Double] = []
        for (plate, count) in zip(plates, counts) {
            side += Array(repeating: plate.weight.inUnit, count: count)
        }
        return PlateLoading(system: inventory.system, bar: bar, perSide: side, total: (barWeight + 2 * sum).inUnit)
    }

    /// Greedy from the heaviest plate down: as many of each plate as fit, backing off one at a
    /// time until what's left can be made by the plates below. Returns a count per plate.
    private func fill(_ sum: Hundredths) -> [Int] {
        var remaining = sum
        var counts: [Int] = []
        for (index, plate) in plates.enumerated() {
            let most = min(plate.pairs, remaining / plate.weight)
            let count = stride(from: most, through: 0, by: -1).first {
                sums[index + 1].contains((remaining - $0 * plate.weight).count)
            }
            counts.append(count ?? 0)
            remaining -= (count ?? 0) * plate.weight
        }
        return counts
    }
}
