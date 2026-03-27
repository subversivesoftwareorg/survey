import Foundation

struct OUIFile: Codable {
    let version: String
    let description: String
    let entries: [String: String]
}

@Observable
final class OUIDatabase {
    private var entries: [String: String] = [:]
    private(set) var isLoaded = false

    init() {
        loadDatabase()
    }

    func loadDatabase() {
        guard let url = Bundle.main.url(
            forResource: "oui_database",
            withExtension: "json"
        ) else {
            print("OUIDatabase: oui_database.json not found in bundle")
            return
        }

        do {
            let data = try Data(contentsOf: url)
            let file = try JSONDecoder().decode(OUIFile.self, from: data)
            entries = file.entries
            isLoaded = true
        } catch {
            print("OUIDatabase: Failed to decode: \(error)")
        }
    }

    /// Load from raw data (for testing)
    func load(from data: Data) throws {
        let file = try JSONDecoder().decode(OUIFile.self, from: data)
        entries = file.entries
        isLoaded = true
    }

    /// Look up manufacturer by BSSID (MAC address)
    /// Tries the first 3 octets (e.g., "00:1A:2B")
    func lookupManufacturer(bssid: String) -> String? {
        let normalized = bssid.uppercased().replacingOccurrences(of: "-", with: ":")
        let components = normalized.split(separator: ":")
        guard components.count >= 3 else { return nil }
        let prefix = components[0..<3].joined(separator: ":")
        return entries[prefix]
    }
}
