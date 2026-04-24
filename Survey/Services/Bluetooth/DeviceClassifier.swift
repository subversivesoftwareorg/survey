import Foundation
import CoreBluetooth

struct ClassificationResult {
    let signatureName: String
    let category: DeviceCategory
    let threatLevel: ThreatLevel
    let description: String
    let matchType: MatchType

    enum MatchType: String {
        case manufacturerDataPrefix
        case companyID
        case serviceUUID
        case namePattern
        case localName
    }
}

@Observable
final class DeviceClassifier {
    let signatureDB: SignatureDatabase

    init(signatureDB: SignatureDatabase) {
        self.signatureDB = signatureDB
    }

    /// Classify a BLE peripheral based on advertisement data.
    /// Priority: manufacturer data prefix > company ID > service UUID > name pattern > local name
    func classify(
        manufacturerData: Data?,
        serviceUUIDs: [CBUUID]?,
        localName: String?
    ) -> ClassificationResult? {
        // Priority 1: Manufacturer data prefix match (most specific)
        if let mfgData = manufacturerData, mfgData.count >= 2 {
            let companyID = mfgData.companyID!
            let dataHex = mfgData.dropFirst(2).hexString

            for sig in signatureDB.signatures {
                guard let prefix = sig.manufacturerDataPrefix else { continue }
                if sig.parsedCompanyIDs.contains(companyID) &&
                    dataHex.hasPrefix(prefix.lowercased()) {
                    return ClassificationResult(
                        signatureName: sig.name,
                        category: sig.deviceCategory,
                        threatLevel: sig.threatLevel,
                        description: sig.description,
                        matchType: .manufacturerDataPrefix
                    )
                }
            }

            // Priority 2: Company ID match (without prefix requirement)
            for sig in signatureDB.signatures {
                guard sig.manufacturerDataPrefix == nil else { continue }
                if sig.parsedCompanyIDs.contains(companyID) {
                    return ClassificationResult(
                        signatureName: sig.name,
                        category: sig.deviceCategory,
                        threatLevel: sig.threatLevel,
                        description: sig.description,
                        matchType: .companyID
                    )
                }
            }
        }

        // Priority 3: Service UUID match
        if let uuids = serviceUUIDs {
            let uuidStrings = Set(uuids.map { $0.uuidString.uppercased() })
            for sig in signatureDB.signatures {
                guard let sigUUIDs = sig.serviceUUIDs else { continue }
                for sigUUID in sigUUIDs {
                    if uuidStrings.contains(sigUUID.uppercased()) {
                        return ClassificationResult(
                            signatureName: sig.name,
                            category: sig.deviceCategory,
                            threatLevel: sig.threatLevel,
                            description: sig.description,
                            matchType: .serviceUUID
                        )
                    }
                }
            }
        }

        // Priority 4: Name pattern match (explicit patterns from signature)
        if let name = localName?.lowercased(), !name.isEmpty {
            for sig in signatureDB.signatures {
                guard let patterns = sig.namePatterns else { continue }
                for pattern in patterns {
                    if name.contains(pattern.lowercased()) {
                        return ClassificationResult(
                            signatureName: sig.name,
                            category: sig.deviceCategory,
                            threatLevel: sig.threatLevel,
                            description: sig.description,
                            matchType: .namePattern
                        )
                    }
                }
            }

            // Priority 5: Fuzzy local name match (legacy — signatures without namePatterns)
            for sig in signatureDB.signatures {
                guard sig.namePatterns == nil,
                      sig.companyIDs == nil || sig.companyIDs!.isEmpty,
                      sig.serviceUUIDs == nil || sig.serviceUUIDs!.isEmpty else { continue }
                let sigNameLower = sig.name.lowercased()
                if name.contains(sigNameLower) || sigNameLower.contains(name) {
                    return ClassificationResult(
                        signatureName: sig.name,
                        category: sig.deviceCategory,
                        threatLevel: sig.threatLevel,
                        description: sig.description,
                        matchType: .localName
                    )
                }
            }
        }

        return nil
    }
}
