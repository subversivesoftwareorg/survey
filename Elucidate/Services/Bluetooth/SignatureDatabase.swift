import Foundation

struct BLESignature: Codable {
    let name: String
    let category: String
    let threat: String
    let companyIDs: [String]?
    let manufacturerDataPrefix: String?
    let serviceUUIDs: [String]?
    let description: String

    var parsedCompanyIDs: [UInt16] {
        companyIDs?.compactMap { hex -> UInt16? in
            let cleaned = hex.hasPrefix("0x") ? String(hex.dropFirst(2)) : hex
            return UInt16(cleaned, radix: 16)
        } ?? []
    }

    var deviceCategory: DeviceCategory {
        DeviceCategory(rawValue: category) ?? .other
    }

    var threatLevel: ThreatLevel {
        ThreatLevel(rawValue: threat) ?? .info
    }
}

struct SignatureFile: Codable {
    let version: String
    let signatures: [BLESignature]
}

@Observable
final class SignatureDatabase {
    private(set) var signatures: [BLESignature] = []
    private(set) var isLoaded = false

    init() {
        loadSignatures()
    }

    func loadSignatures() {
        guard let url = Bundle.main.url(
            forResource: "ble_signatures",
            withExtension: "json"
        ) else {
            print("SignatureDatabase: ble_signatures.json not found in bundle")
            return
        }

        do {
            let data = try Data(contentsOf: url)
            let file = try JSONDecoder().decode(SignatureFile.self, from: data)
            signatures = file.signatures
            isLoaded = true
        } catch {
            print("SignatureDatabase: Failed to decode signatures: \(error)")
        }
    }

    /// Load from raw data (for testing)
    func load(from data: Data) throws {
        let file = try JSONDecoder().decode(SignatureFile.self, from: data)
        signatures = file.signatures
        isLoaded = true
    }

    func signatures(forCategory category: DeviceCategory) -> [BLESignature] {
        signatures.filter { $0.deviceCategory == category }
    }
}
