import SwiftUI
import SwiftData

@main
struct ElucidateApp: App {
    var sharedModelContainer: ModelContainer = {
        let schema = Schema([
            DetectedDevice.self,
            LocationSnapshot.self,
            NetworkRecord.self,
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
        }
        .modelContainer(sharedModelContainer)
        .defaultSize(width: 900, height: 650)
    }
}
