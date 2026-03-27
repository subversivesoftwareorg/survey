# Elucidate

A macOS privacy awareness tool that shows you what your computer reveals about itself through Bluetooth, WiFi, and location services — in real time.

## What it does

Most computers continuously broadcast information that nearby devices, networks, and observers can collect without your knowledge. Elucidate makes this visible:

- **Bluetooth** — Scans for nearby BLE devices and identifies them by type (smart glasses, trackers, wearables, computers, IoT devices). Alerts on high-risk devices like AirTags and surveillance hardware.
- **WiFi** — Analyzes your current network connection, fingerprints the access point type (home router, corporate, hotspot, transit, etc.), grades the encryption, scans nearby networks, and audits the list of networks your Mac will silently auto-join.
- **Location** — Tracks what your location permission settings expose and scores your overall privacy posture across all three dimensions.

---

## Requirements

- macOS 14.0 (Sonoma) or later
- Xcode 15+
- [xcodegen](https://github.com/yonaskolb/XcodeGen) (`brew install xcodegen`)

---

## Getting started

```bash
git clone <repo>
cd elucidate.app
xcodegen generate
open Elucidate.xcodeproj
```

Build and run. The first launch shows a brief onboarding walkthrough. Grant Bluetooth and Location permissions when prompted — both are needed for full functionality.

> The app sandbox is disabled in `Elucidate.entitlements` to allow CoreWLAN access during development. Re-enable it before any App Store submission.

---

## Architecture

The project follows a straightforward service/view split using SwiftUI + `@Observable` (Swift 5.9 observation framework) and SwiftData for persistence.

```
Elucidate/
├── App/
│   └── ElucidateApp.swift          # App entry point, SwiftData container
├── Models/                         # SwiftData persistent models
│   ├── DetectedDevice.swift        # BLE device record
│   ├── NetworkRecord.swift         # WiFi connection record
│   └── LocationSnapshot.swift      # GPS coordinate snapshot
├── Services/
│   ├── Bluetooth/
│   │   ├── BLEScanner.swift        # CoreBluetooth scanning + notification dispatch
│   │   ├── DeviceClassifier.swift  # 4-tier signature matching
│   │   └── SignatureDatabase.swift # ble_signatures.json loader
│   ├── WiFi/
│   │   ├── WiFiAnalyzer.swift      # CoreWLAN current/nearby/saved network data
│   │   ├── APFingerprinter.swift   # AP category + security grade classification
│   │   ├── ThreatAssessor.swift    # Suspicious SSID evaluation
│   │   └── OUIDatabase.swift       # BSSID → manufacturer lookup
│   └── Location/
│       ├── LocationTracker.swift   # CoreLocation wrapper + SwiftData persistence
│       ├── PrivacyScorer.swift     # Composite privacy score (0–100)
│       └── SettingsGuide.swift     # Educational step definitions
├── Views/
│   ├── MainTabView.swift           # Service setup + 4-tab shell + onboarding
│   ├── Bluetooth/
│   │   ├── BluetoothDashboardView.swift
│   │   ├── DeviceDetailView.swift
│   │   └── DeviceListView.swift
│   ├── WiFi/
│   │   ├── WiFiDashboardView.swift
│   │   ├── NetworkDetailView.swift
│   │   ├── NetworkHistoryView.swift
│   │   ├── NearbyNetworksView.swift
│   │   └── SavedNetworksView.swift
│   ├── Location/
│   │   ├── LocationDashboardView.swift
│   │   ├── LocationHistoryMapView.swift
│   │   ├── TrackingScoreView.swift
│   │   └── SettingsGuideView.swift
│   └── Shared/
│       ├── RiskBadge.swift         # Threat level + security grade badges
│       └── ProximityIndicator.swift
├── Extensions/
│   └── Data+Hex.swift              # Hex conversion + BLE company ID parsing
└── Resources/
    ├── ble_signatures.json         # ~130 BLE device signatures
    ├── oui_database.json           # MAC prefix → vendor name
    ├── suspicious_ssids.json       # ~90 risky SSIDs in 4 categories
    └── ap_fingerprint_patterns.json # ~40 AP classification patterns
```

Services are instantiated once in `MainTabView` and distributed to child views via SwiftUI's `.environment()` modifier — no singletons, no global state.

---

## Features in detail

### Bluetooth tab

Scans continuously using `CBCentralManager` with duplicate detection enabled (for live RSSI updates). Each discovered peripheral is run through `DeviceClassifier`, which applies four matching tiers in priority order:

1. Manufacturer data prefix + Company ID (most specific)
2. Company ID alone
3. Advertised service UUIDs
4. Local name substring match

Devices are classified into categories (`glasses`, `tracker`, `wearable`, `other`) with threat levels (`high`, `medium`, `low`, `info`). High-threat devices trigger a `UserNotifications` alert.

The signature database (`ble_signatures.json`) covers smart glasses (Meta Ray-Ban, Snap Spectacles, Vuzix), trackers (AirTag, Tile, Samsung SmartTag, Chipolo), audio devices, computers, fitness wearables, smart home hardware, retail/commercial beacons, hospital RTLS, and more.

### WiFi tab

Reads the current connection via `CWInterface` (CoreWLAN):

- **Network profile** — Classifies the AP type (mobile hotspot, ISP gateway, home router, corporate, venue, transit, retail, IoT) by matching the SSID against `ap_fingerprint_patterns.json`. Reports a security grade (A–F) based on the encryption protocol: WPA3=A, WPA2=B, WPA/TKIP=C, WEP=D, open=F.
- **Security detail** — Distinguishes all CWSecurity levels including WPA3, WPA2/WPA3 Transition, OWE, and WEP.
- **Signal quality** — Shows RSSI, noise floor, SNR, channel, and band (2.4/5/6 GHz).
- **Nearby networks** — Triggers an active scan via `scanForNetworks(withName:)`, displays all visible APs grouped by fingerprinted category with signal bars and security grade badges.
- **Saved networks** — Reads `CWNetworkProfile` entries from the interface configuration. Each saved network is assessed against the suspicious SSID database and fuzzy keyword patterns. Open (unencrypted) saved networks are flagged high-risk because macOS will silently auto-join any network with a matching name.
- **Connection history** — SwiftData query of past connections with threat assessment.

### Location tab

Wraps `CLLocationManager` with a 50-meter distance filter. Location snapshots are stored in SwiftData and visualized on a MapKit map. The privacy score computes a 0–100 exposure number from three weighted components:

| Component | Max points | Condition |
|-----------|-----------|-----------|
| Location | 40 | `authorizedAlways` |
| Bluetooth | 20 | `poweredOn` |
| WiFi | 30 | Connected to open network |

The Settings Guide walks through the macOS System Settings panels for Location, Bluetooth, and WiFi with direct deep links.

---

## Reference databases

All databases are JSON files bundled with the app and loaded at startup.

### `ble_signatures.json`

Each signature entry:
```json
{
  "name": "Meta Ray-Ban Smart Glasses",
  "category": "glasses",
  "threat": "high",
  "companyIDs": ["0x06D4"],
  "manufacturerDataPrefix": "D406",
  "serviceUUIDs": [],
  "description": "Meta/Facebook Ray-Ban Stories & newer smart glasses"
}
```

Match fields are optional and independent — a signature can match by company ID, manufacturer data prefix, service UUID, or name. `DeviceClassifier` tries the most specific match first.

### `ap_fingerprint_patterns.json`

Each pattern entry:
```json
{
  "id": "mobile_hotspot_iphone",
  "category": "mobile_hotspot",
  "label": "iPhone Personal Hotspot",
  "ssidRules": [{ "type": "contains", "value": "iPhone" }],
  "ouiHints": [],
  "priority": 100
}
```

Rule types: `exact`, `prefix`, `suffix`, `contains`. OUI hints are matched against the first three octets of the BSSID. Highest-priority matching pattern wins.

### `suspicious_ssids.json`

Four categories with distinct threat levels and recommendations:

| Category | Threat | Examples |
|----------|--------|---------|
| `attack_tools` | high | WiFi Pineapple, KARMA, EvilAP |
| `honeypot_lures` | high | Free WiFi, Open Internet, Guest Network |
| `impersonation_targets` | medium | xfinitywifi, Starbucks, Delta WiFi |
| `default_ssids` | low | linksys, NETGEAR, TP-Link |

---

## Project configuration

The project is defined in `project.yml` and managed by xcodegen. Regenerate the `.xcodeproj` any time after editing `project.yml` or adding/removing source files:

```bash
xcodegen generate
```

Frameworks: CoreBluetooth, CoreLocation, CoreWLAN, MapKit, UserNotifications.

The app uses SwiftData and requires macOS 14+ for the `@Observable` macro and `@Model` persistence layer.

---

## Data and privacy

All data (detected devices, location snapshots, network records) stays on-device in the local SwiftData store. Nothing is transmitted externally. The Settings tab provides a full JSON export and a one-tap "Clear All Data" option.

The app itself has no network requests, no analytics, and no telemetry.
