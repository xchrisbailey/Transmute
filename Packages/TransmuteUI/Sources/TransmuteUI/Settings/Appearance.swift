import SwiftUI

/// How the app looks on this device: follow the system, or stay light or dark. Kept in
/// `UserDefaults` rather than the profile, since a Mac on a bright desk and a phone in a dim
/// gym can want different things. The watch is always dark.
///
///     @AppStorage(Appearance.defaultsKey) private var appearance = Appearance.system
public enum Appearance: CaseIterable, Identifiable, Sendable {
    /// Light or dark with the system.
    case system
    case light
    case dark

    public static let defaultsKey = "appearance"

    public var id: Self { self }

    /// The color scheme to force, or `nil` to follow the system.
    public var colorScheme: ColorScheme? {
        switch self {
        case .system: nil
        case .light: .light
        case .dark: .dark
        }
    }

    public var name: LocalizedStringResource {
        switch self {
        case .system: SettingsCopy.appearanceSystem
        case .light: SettingsCopy.appearanceLight
        case .dark: SettingsCopy.appearanceDark
        }
    }

    /// The choice stored on this device; `system` when nothing, or nothing known, is stored.
    public static func stored(in defaults: UserDefaults = .standard) -> Appearance {
        defaults.string(forKey: defaultsKey).flatMap(Appearance.init(rawValue:)) ?? .system
    }
}

extension Appearance: RawRepresentable {
    /// Also reads the palette names stored before Bedrock, Mocha (dark) and Latte (light), so a
    /// saved choice survives the update. `@AppStorage` decodes through here.
    public init?(rawValue: String) {
        switch rawValue {
        case "system": self = .system
        case "light", "latte": self = .light
        case "dark", "mocha": self = .dark
        default: return nil
        }
    }

    public var rawValue: String {
        switch self {
        case .system: "system"
        case .light: "light"
        case .dark: "dark"
        }
    }
}

extension View {
    /// Applies the appearance chosen on this device. Put it at the root of each window.
    public func appearance(_ appearance: Appearance) -> some View {
        preferredColorScheme(appearance.colorScheme)
    }
}
