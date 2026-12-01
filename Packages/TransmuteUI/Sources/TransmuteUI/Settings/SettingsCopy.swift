import Foundation

/// The Settings screen's own strings are in the TransmuteSettingsUI target.
public enum SettingsCopy {
    public static let title = LocalizedStringResource(
        "plain.settings.title", defaultValue: "Settings", bundle: .main,
        comment: "plain. Screen title, and the button that opens it.")

    public static let appearanceSystem = LocalizedStringResource(
        "plain.settings.appearance.system", defaultValue: "System", bundle: .main,
        comment: "plain. Appearance choice: follow the system's light or dark mode.")

    public static let appearanceLight = LocalizedStringResource(
        "plain.settings.appearance.light", defaultValue: "Light", bundle: .main,
        comment: "plain. Appearance choice: always light.")

    public static let appearanceDark = LocalizedStringResource(
        "plain.settings.appearance.dark", defaultValue: "Dark", bundle: .main,
        comment: "plain. Appearance choice: always dark.")
}
