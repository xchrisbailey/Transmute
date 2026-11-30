import Foundation

/// Which units the user sees. Everything is stored metric and converted at the edges.
public enum UnitSystem: String, Codable, CaseIterable, Sendable {
    /// Kilograms, centimetres, kilometres.
    case metric
    /// Pounds, feet and inches, miles.
    case imperial

    /// The system the locale uses. The US, Liberia and Myanmar get imperial.
    public static func preferred(for locale: Locale = .current) -> UnitSystem {
        locale.measurementSystem == .metric ? .metric : .imperial
    }

    /// A weight in this system's unit, converted to kilograms.
    public func kilograms(fromDisplay value: Double) -> Double {
        self == .metric ? value : value / Units.poundsPerKilogram
    }

    /// A weight in kilograms, converted to this system's unit.
    public func display(kilograms: Double) -> Double {
        self == .metric ? kilograms : kilograms * Units.poundsPerKilogram
    }
}

/// Converts and formats metric values for display. Create one per screen with
/// `Units(profile)`, which reads the profile's choices and falls back to the locale.
///
/// Weight, height and distance are each chosen on their own; one left alone follows the
/// device's locale. This is the only place that decides which unit a quantity is shown in.
public struct Units: Sendable {
    /// Kilograms or pounds.
    public let weight: UnitSystem
    /// Centimetres, or feet and inches.
    public let height: UnitSystem
    /// Kilometres or miles.
    public let distance: UnitSystem
    public let locale: Locale

    public static let poundsPerKilogram = 2.204_622_621_8
    public static let centimetresPerInch = 2.54
    public static let metresPerMile = 1_609.344

    /// - Parameters:
    ///   - weight: The unit for weights; `nil` follows the locale. Likewise `height` and `distance`.
    public init(
        weight: UnitSystem? = nil, height: UnitSystem? = nil, distance: UnitSystem? = nil, locale: Locale = .current
    ) {
        let device = UnitSystem.preferred(for: locale)
        self.weight = weight ?? device
        self.height = height ?? device
        self.distance = distance ?? device
        self.locale = locale
    }

    /// Every quantity in one system, for a screen that has no profile to ask, such as the plate
    /// kit, which is marked in a unit of its own.
    public init(all system: UnitSystem, locale: Locale = .current) {
        self.init(weight: system, height: system, distance: system, locale: locale)
    }

    /// The units a profile asks for. With no profile, the locale's.
    public init(_ profile: Profile?, locale: Locale = .current) {
        let choices = profile?.unitChoices ?? UnitChoices()
        self.init(weight: choices.weight, height: choices.height, distance: choices.distance, locale: locale)
    }

    /// The symbol a weight is shown with: "kg" or "lb".
    public var weightSymbol: String {
        weight == .metric ? "kg" : "lb"
    }

    public func displayWeight(kg: Double) -> Double {
        weight.display(kilograms: kg)
    }

    /// A weight the user entered, converted to kilograms for storage.
    public func kilograms(fromDisplay value: Double) -> Double {
        weight.kilograms(fromDisplay: value)
    }

    /// e.g. "115 kg" or "253.5 lb". Rounded to the nearest 0.5 in either unit.
    public func formatWeight(kg: Double) -> String {
        let value = (displayWeight(kg: kg) * 2).rounded() / 2
        return "\(value.formatted(.number.precision(.fractionLength(0...1)).locale(locale))) \(weightSymbol)"
    }

    /// e.g. "1.25 kg" or "2.5 lb". Takes a value already in this unit and keeps two decimals,
    /// since an increment is often a quarter or an eighth of a unit.
    public func formatIncrement(_ displayValue: Double) -> String {
        "\(displayValue.formatted(.number.precision(.fractionLength(0...2)).locale(locale))) \(weightSymbol)"
    }

    /// Feet and whole inches, e.g. 175.26 cm → (5, 9).
    public static func feetAndInches(cm: Double) -> (feet: Int, inches: Int) {
        let totalInches = Int((cm / centimetresPerInch).rounded())
        return (totalInches / 12, totalInches % 12)
    }

    public static func centimetres(feet: Int, inches: Double) -> Double {
        (Double(feet) * 12 + inches) * centimetresPerInch
    }

    /// e.g. "175 cm" or "5′9″".
    public func formatHeight(cm: Double) -> String {
        switch height {
        case .metric:
            return "\(Int(cm.rounded())) cm"
        case .imperial:
            let (feet, inches) = Self.feetAndInches(cm: cm)
            return "\(feet)′\(inches)″"
        }
    }

    /// Short distances stay in metres in both systems, as they do on a track or court.
    /// Longer ones use kilometres or miles.
    public func formatDistance(meters: Double) -> String {
        let number = FloatingPointFormatStyle<Double>.number.precision(.fractionLength(0...2)).locale(locale)
        if meters < 1_000 {
            return "\(Int(meters.rounded())) m"
        }
        switch distance {
        case .metric: return "\((meters / 1_000).formatted(number)) km"
        case .imperial: return "\((meters / Self.metresPerMile).formatted(number)) mi"
        }
    }

    /// A duration as a clock, e.g. 108 → "1:48", 3_725 → "1:02:05".
    public static func clock(seconds: Double) -> String {
        let total = Int(seconds.rounded())
        let (hours, minutes, secs) = (total / 3_600, (total % 3_600) / 60, total % 60)
        let tail = String(format: "%02d", secs)
        return hours > 0 ? "\(hours):\(String(format: "%02d", minutes)):\(tail)" : "\(minutes):\(tail)"
    }
}
