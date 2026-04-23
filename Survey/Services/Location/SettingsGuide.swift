import Foundation
import AppKit

struct SettingsStep: Identifiable {
    let id = UUID()
    let title: String
    let description: String
    let systemImage: String
    let settingsURL: URL?
}

struct SettingsGuide {
    static let locationSteps: [SettingsStep] = [
        SettingsStep(
            title: "Review Location Services",
            description: "Go to System Settings > Privacy & Security > Location Services to see which apps have location access and what level (Never, While Using, Always).",
            systemImage: "location.fill",
            settingsURL: URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_LocationServices")
        ),
        SettingsStep(
            title: "Use 'While Using' Instead of 'Always'",
            description: "For most apps, 'While Using the App' is sufficient. 'Always' lets apps track you in the background continuously.",
            systemImage: "clock.fill",
            settingsURL: nil
        ),
        SettingsStep(
            title: "Disable Precise Location",
            description: "Toggle off 'Precise Location' for apps that don't need it. They'll get your approximate area instead of exact coordinates.",
            systemImage: "target",
            settingsURL: nil
        ),
        SettingsStep(
            title: "Disable Location-Based Suggestions",
            description: "System Settings > Privacy & Security > Location Services > System Services. Turn off location-based suggestions and ads.",
            systemImage: "megaphone.fill",
            settingsURL: URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_LocationServices")
        ),
    ]

    static let bluetoothSteps: [SettingsStep] = [
        SettingsStep(
            title: "Turn Off Bluetooth When Not Needed",
            description: "Bluetooth broadcasts your device's presence. Turn it off from System Settings when not in use.",
            systemImage: "antenna.radiowaves.left.and.right",
            settingsURL: URL(string: "x-apple.systempreferences:com.apple.BluetoothSettings")
        ),
        SettingsStep(
            title: "Review Bluetooth Permissions",
            description: "System Settings > Privacy & Security > Bluetooth. See which apps have requested Bluetooth access.",
            systemImage: "list.bullet.rectangle",
            settingsURL: URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Bluetooth")
        ),
    ]

    static let wifiSteps: [SettingsStep] = [
        SettingsStep(
            title: "Avoid Open Networks",
            description: "Open networks have no encryption. Anyone nearby can see your unencrypted traffic. Use a VPN if you must connect.",
            systemImage: "lock.shield.fill",
            settingsURL: URL(string: "x-apple.systempreferences:com.apple.preference.network?Wi-Fi")
        ),
        SettingsStep(
            title: "Remove Unused Saved Networks",
            description: "Your Mac broadcasts saved network names when searching, which can be used to track you. Remove networks you no longer use.",
            systemImage: "wifi.slash",
            settingsURL: URL(string: "x-apple.systempreferences:com.apple.preference.network?Wi-Fi")
        ),
        SettingsStep(
            title: "Use a VPN on Public WiFi",
            description: "When connected to public WiFi, use a VPN to encrypt your traffic and prevent eavesdropping.",
            systemImage: "lock.fill",
            settingsURL: nil
        ),
    ]

    static func openSettings(url: URL?) {
        guard let url else { return }
        NSWorkspace.shared.open(url)
    }
}
