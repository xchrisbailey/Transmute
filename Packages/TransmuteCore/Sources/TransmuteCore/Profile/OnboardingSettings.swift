import Foundation

/// The units and plates a new profile starts with. Onboarding asks for them; afterwards
/// Settings owns them, so a `ProfileDraft` never carries them.
public struct OnboardingSettings: Equatable, Sendable {
    /// Each is `nil` to follow the device. Onboarding picks one system for all three, and
    /// Settings changes them one at a time later.
    public private(set) var weightUnit: UnitSystem?
    public private(set) var heightUnit: UnitSystem?
    public private(set) var distanceUnit: UnitSystem?
    public var plates: PlateInventory

    public init(locale: Locale = .current) {
        weightUnit = nil
        heightUnit = nil
        distanceUnit = nil
        plates = PlateInventory(.commercialGym, system: .preferred(for: locale))
    }

    public func units(locale: Locale = .current) -> Units {
        Units(weight: weightUnit, height: heightUnit, distance: distanceUnit, locale: locale)
    }

    /// Picking the device's own system keeps following the device.
    public mutating func select(_ system: UnitSystem, locale: Locale = .current) {
        let choice = system == .preferred(for: locale) ? nil : system
        weightUnit = choice
        heightUnit = choice
        distanceUnit = choice
    }

    /// The chosen bar's weight; setting it changes that bar in `plates`.
    public var barKg: Double {
        get { plates.barKg }
        set { plates.setBarKg(newValue) }
    }

    public func apply(to profile: Profile) {
        profile.weightUnit = weightUnit
        profile.heightUnit = heightUnit
        profile.distanceUnit = distanceUnit
        profile.plates = plates
    }
}
