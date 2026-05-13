import Foundation
import CoreWLAN

struct SavedNetworkProfile: Identifiable {
    let id = UUID()
    let ssid: String
    let securityDescription: String
    let isOpen: Bool
}

struct NearbyNetwork: Identifiable {
    let id = UUID()
    let ssid: String
    let bssid: String?
    let rssi: Int
    let noise: Int
    let channelNumber: Int
    let channelBand: String
    let securityDescription: String
    let isSecure: Bool

    var snr: Int { rssi - noise }
    var signalStrength: Double { max(0, min(1.0, Double(rssi + 100) / 70.0)) }
}

@Observable
final class WiFiAnalyzer {
    private(set) var currentSSID: String?
    private(set) var currentBSSID: String?
    private(set) var signalStrength: Double = 0
    private(set) var isConnected: Bool = false
    private(set) var lastFetchError: String?

    // Raw fields for fingerprinting
    private(set) var securityDescription: String = ""
    private(set) var rssi: Int = 0
    private(set) var noise: Int = 0
    private(set) var channelNumber: Int = 0
    private(set) var channelBand: String = "Unknown"

    private(set) var nearbyNetworks: [NearbyNetwork] = []
    private(set) var savedNetworks: [SavedNetworkProfile] = []

    // Multi-interface support
    private(set) var availableInterfaces: [String] = []
    var selectedInterface: String?

    var isSecure: Bool { !securityDescription.isEmpty && securityDescription != "None" }

    /// Discover all WiFi interfaces (built-in + USB adapters).
    func refreshInterfaces() {
        let names = CWWiFiClient.shared().interfaces()?.compactMap { $0.interfaceName } ?? []
        availableInterfaces = names
        // Auto-select if nothing selected or current selection is gone
        if selectedInterface == nil || !names.contains(selectedInterface ?? "") {
            selectedInterface = names.first
        }
    }

    private func currentInterface() -> CWInterface? {
        if let name = selectedInterface {
            return CWWiFiClient.shared().interface(withName: name)
        }
        return CWWiFiClient.shared().interface()
    }

    func fetchCurrentNetwork() async {
        refreshInterfaces()

        guard let interface = currentInterface() else {
            clearState()
            lastFetchError = "No WiFi interface found"
            return
        }

        guard let ssid = interface.ssid() else {
            clearState()
            lastFetchError = "Not connected to WiFi"
            return
        }

        currentSSID = ssid
        currentBSSID = interface.bssid()

        let rawRssi = interface.rssiValue()
        rssi = rawRssi
        signalStrength = max(0, min(1.0, Double(rawRssi + 100) / 70.0))

        noise = interface.noiseMeasurement()

        securityDescription = securityString(interface.security())

        if let ch = interface.wlanChannel() {
            channelNumber = ch.channelNumber
            channelBand = bandString(ch.channelBand)
        } else {
            channelNumber = 0
            channelBand = "Unknown"
        }

        isConnected = true
        lastFetchError = nil
    }

    func fetchSavedNetworks() {
        guard let set = currentInterface()?.configuration()?.networkProfiles else {
            savedNetworks = []
            return
        }
        savedNetworks = set.array.compactMap { obj -> SavedNetworkProfile? in
            guard let profile = obj as? CWNetworkProfile,
                  let ssid = profile.ssid, !ssid.isEmpty else { return nil }
            let sec = profile.security
            return SavedNetworkProfile(
                ssid: ssid,
                securityDescription: securityString(sec),
                isOpen: sec == .none
            )
        }
    }

    func scanNearbyNetworks() async {
        guard let interface = currentInterface() else { return }
        do {
            let networks = try interface.scanForNetworks(withName: nil)
            nearbyNetworks = networks.compactMap { (net: CWNetwork) -> NearbyNetwork? in
                guard let ssid = net.ssid, !ssid.isEmpty else { return nil }
                let ch = net.wlanChannel
                let secDesc = networkSecurityString(net)
                return NearbyNetwork(
                    ssid: ssid,
                    bssid: net.bssid,
                    rssi: net.rssiValue,
                    noise: net.noiseMeasurement,
                    channelNumber: ch?.channelNumber ?? 0,
                    channelBand: ch.map { bandString($0.channelBand) } ?? "Unknown",
                    securityDescription: secDesc,
                    isSecure: secDesc != "None"
                )
            }
            .sorted { $0.rssi > $1.rssi }
        } catch {
            print("WiFiAnalyzer scan error: \(error.localizedDescription)")
        }
    }

    /// Determine best-available security description for a scanned CWNetwork.
    private func networkSecurityString(_ net: CWNetwork) -> String {
        let ordered: [(CWSecurity, String)] = [
            (.wpa3Enterprise,     "WPA3 Enterprise"),
            (.wpa3Personal,       "WPA3 Personal"),
            (.OWE,                "OWE (Enhanced Open)"),
            (.wpa3Transition,     "WPA2/WPA3 Transition"),
            (.oweTransition,      "OWE Transition"),
            (.wpa2Enterprise,     "WPA2 Enterprise"),
            (.enterprise,         "WPA2 Enterprise"),
            (.wpa2Personal,       "WPA2 Personal"),
            (.personal,           "WPA2 Personal"),
            (.wpaEnterpriseMixed, "WPA/WPA2 Enterprise Mixed"),
            (.wpaEnterprise,      "WPA Enterprise"),
            (.wpaPersonalMixed,   "WPA/WPA2 Mixed"),
            (.wpaPersonal,        "WPA Personal"),
            (.dynamicWEP,         "Dynamic WEP"),
            (.WEP,                "WEP"),
        ]
        for (type, label) in ordered {
            if net.supportsSecurity(type) { return label }
        }
        return "None"
    }

    // MARK: Helpers

    private func securityString(_ security: CWSecurity) -> String {
        switch security {
        case .none:                 return "None"
        case .WEP:                  return "WEP"
        case .wpaPersonal:          return "WPA Personal"
        case .wpaPersonalMixed:     return "WPA/WPA2 Mixed"
        case .wpa2Personal:         return "WPA2 Personal"
        case .personal:             return "WPA2 Personal"
        case .wpa3Personal:         return "WPA3 Personal"
        case .wpaEnterprise:        return "WPA Enterprise"
        case .wpaEnterpriseMixed:   return "WPA/WPA2 Enterprise Mixed"
        case .wpa2Enterprise:       return "WPA2 Enterprise"
        case .enterprise:           return "WPA2 Enterprise"
        case .wpa3Enterprise:       return "WPA3 Enterprise"
        case .wpa3Transition:       return "WPA2/WPA3 Transition"
        case .OWE:                  return "OWE (Enhanced Open)"
        case .oweTransition:        return "OWE Transition"
        case .dynamicWEP:           return "Dynamic WEP"
        case .unknown:              return "Unknown"
        @unknown default:           return "Unknown"
        }
    }

    private func bandString(_ band: CWChannelBand) -> String {
        switch band {
        case .band2GHz:     return "2.4 GHz"
        case .band5GHz:     return "5 GHz"
        case .band6GHz:     return "6 GHz"
        case .bandUnknown:  return "Unknown"
        @unknown default:   return "Unknown"
        }
    }

    private func clearState() {
        currentSSID = nil
        currentBSSID = nil
        signalStrength = 0
        isConnected = false
        rssi = 0
        noise = 0
        channelNumber = 0
        channelBand = "Unknown"
        securityDescription = ""
    }
}
