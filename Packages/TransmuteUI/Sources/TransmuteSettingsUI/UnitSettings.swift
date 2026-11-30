import Foundation
import TransmuteCore

/// The three unit choices as Settings shows them: weight is always kilograms or pounds,
/// while height and distance can each match the device (`nil`).
///
/// A profile stores a choice for each unit, `nil` for matching the device. Weight is shown as
/// a choice of kilograms or pounds, so a weight that matches the device shows the device's.
struct UnitSettings: Equatable {
    var weight: UnitSystem
    var height: UnitSystem?
    var distance: UnitSystem?

    init(weight: UnitSystem, height: UnitSystem? = nil, distance: UnitSystem? = nil) {
        self.weight = weight
        self.height = height
        self.distance = distance
    }

    init(_ profile: Profile, locale: Locale = .current) {
        let choices = profile.unitChoices
        weight = choices.weight ?? .preferred(for: locale)
        height = choices.height
        distance = choices.distance
    }

    func apply(to profile: Profile) {
        profile.setUnitChoices(UnitChoices(weight: weight, height: height, distance: distance))
    }
}

/// Whether sets show RPE or % of 1RM: by experience level until the person chooses.
enum EffortChoice: Hashable, CaseIterable {
    /// Hidden for beginners, shown to everyone else.
    case automatic
    case always
    case never

    init(_ stored: Bool?) {
        switch stored {
        case nil: self = .automatic
        case true?: self = .always
        case false?: self = .never
        }
    }

    /// The value `WorkoutPreferences` stores.
    var stored: Bool? {
        switch self {
        case .automatic: nil
        case .always: true
        case .never: false
        }
    }

    /// The automatic choice says what it currently does, so nobody has to work it out.
    func label(automaticShows: Bool) -> LocalizedStringResource {
        switch self {
        case .automatic:
            automaticShows ? SettingsScreenCopy.effortAutomaticShown : SettingsScreenCopy.effortAutomaticHidden
        case .always: SettingsScreenCopy.effortAlways
        case .never: SettingsScreenCopy.effortNever
        }
    }
}

enum RestChoices {
    /// The rest times to offer: the standard ones, plus the stored one if a backup or another
    /// device brought in something else.
    static func including(_ current: Double) -> [Double] {
        Set(WorkoutPreferences.restChoices + [current]).sorted()
    }

    /// e.g. "45 sec" or "1 min, 30 sec".
    static func label(_ seconds: Double, locale: Locale = .current) -> String {
        Duration.seconds(seconds).formatted(
            .units(allowed: [.minutes, .seconds], width: .abbreviated).locale(locale))
    }
}
