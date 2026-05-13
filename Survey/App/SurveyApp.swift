import SwiftUI
import SwiftData

@main
struct SurveyApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

    @State private var showBluetoothHelp = false
    @State private var showWiFiHelp = false
    @State private var showLocationHelp = false
    @State private var showSDRHelp = false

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
                .sheet(isPresented: $showSDRHelp) { SDRHelpView() }
        }
        .modelContainer(sharedModelContainer)
        .defaultSize(width: 900, height: 650)
        .commands {
            CommandGroup(replacing: .appInfo) {
                Button("About Survey") {
                    appDelegate.showAboutPanel(nil)
                }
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
                Button("SDR Guide") {
                    showSDRHelp = true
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
