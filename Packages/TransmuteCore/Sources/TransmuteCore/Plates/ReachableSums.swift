/// A set of whole numbers from zero up to a limit, one bit each, holding the weights in hundredths
/// that some plates make. Adding a row of plates is a shift and an or, so it costs the length of
/// the set and not how many sums are in it.
struct ReachableSums: Sendable {
    private var words: [UInt64]
    private let bitCount: Int

    /// Holds only zero, in a set that reaches `limit`.
    init(upTo limit: Int) {
        bitCount = limit + 1
        words = Array(repeating: 0, count: (bitCount + 63) / 64)
        words[0] = 1
    }

    func contains(_ value: Int) -> Bool {
        guard value >= 0, value < bitCount else { return false }
        return words[value / 64] & (1 << UInt64(value % 64)) != 0
    }

    /// Adds every member plus `shift`, keeping those still within the limit.
    mutating func formUnion(shiftedBy shift: Int) {
        let wordShift = shift / 64
        let bitShift = UInt64(shift % 64)
        guard wordShift < words.count else { return }
        for index in stride(from: words.count - 1, through: wordShift, by: -1) {
            let source = index - wordShift
            var moved = words[source] << bitShift
            if bitShift > 0, source > 0 { moved |= words[source - 1] >> (64 - bitShift) }
            words[index] |= moved
        }
        let spare = words.count * 64 - bitCount
        if spare > 0 { words[words.count - 1] &= UInt64.max >> UInt64(spare) }
    }

    /// The largest member.
    var last: Int? {
        last(atOrBelow: bitCount - 1)
    }

    /// The largest member no bigger than `limit`.
    func last(atOrBelow limit: Int) -> Int? {
        guard limit >= 0 else { return nil }
        let limit = min(limit, bitCount - 1)
        var index = limit / 64
        var word = words[index] & (UInt64.max >> UInt64(63 - limit % 64))
        while true {
            if word != 0 { return index * 64 + 63 - word.leadingZeroBitCount }
            guard index > 0 else { return nil }
            index -= 1
            word = words[index]
        }
    }

    /// The smallest member no smaller than `start`.
    func first(atOrAbove start: Int) -> Int? {
        guard start < bitCount else { return nil }
        let start = max(start, 0)
        var index = start / 64
        var word = words[index] & (UInt64.max << UInt64(start % 64))
        while true {
            if word != 0 { return index * 64 + word.trailingZeroBitCount }
            index += 1
            guard index < words.count else { return nil }
            word = words[index]
        }
    }
}
