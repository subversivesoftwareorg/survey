import SwiftUI
import SwiftData
import Sparkle

@main
struct SurveyApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

    private let updaterController = SPUStandardUpdaterController(
        startingUpdater: true, updaterDelegate: nil, userDriverDelegate: nil
    )

    @State private var showBluetoothHelp = false
    @State private var showWiFiHelp = false
    @State private var showLocationHelp = false
    var sharedModelContainer: ModelContainer = {
        let schema = Schema([
            DetectedDevice.self,
            LocationSnapshot.self,
            NetworkRecord.self,
            DeviceAnnotation.self,
        ])
        let modelConfiguration = ModelConfiguration(
            schema: schema,
            isStoredInMemoryOnly: false
        )
        do {
            return try ModelContainer(
                for: schema,
                configurations: [modelConfiguration]
            )
        } catch {
            fatalError("Could not create ModelContainer: \(error)")
        }
    }()

    var body: some Scene {
        WindowGroup {
            MainTabView()
                .sheet(isPresented: $showBluetoothHelp) { BluetoothHelpView() }
                .sheet(isPresented: $showWiFiHelp) { WiFiHelpView() }
                .sheet(isPresented: $showLocationHelp) { LocationHelpView() }
        }
        .modelContainer(sharedModelContainer)
        .defaultSize(width: 900, height: 650)
        .commands {
            CommandGroup(replacing: .appInfo) {
                Button("About Survey") {
                    appDelegate.showAboutPanel(nil)
                }
            }

            CommandGroup(after: .appInfo) {
                CheckForUpdatesView(updater: updaterController.updater)
            }

            CommandGroup(replacing: .help) {
                Button("Bluetooth Guide") {
                    showBluetoothHelp = true
                }
                Button("WiFi Guide") {
                    showWiFiHelp = true
                }
                Button("Location Guide") {
                    showLocationHelp = true
                }
                Divider()
                Button("Privacy Settings Walkthrough") {
                    showLocationHelp = true
                }
            }
        }

        Settings {
            SettingsView()
                .modelContainer(sharedModelContainer)
        }
    }
}
