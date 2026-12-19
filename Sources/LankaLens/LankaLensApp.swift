import SwiftUI
import SwiftData

/// App entry point. Builds the SwiftData container once and injects it into the view tree.
/// When launched with `-uiTesting` the store is in-memory and pre-seeded, so UI tests and
/// the recorded demo are deterministic.
@main
struct LankaLensApp: App {
    let container: ModelContainer

    init() {
        let isUITesting = CommandLine.arguments.contains("-uiTesting")
        do {
            container = try ModelContainer(
                for: Finding.self,
                configurations: ModelConfiguration(isStoredInMemoryOnly: isUITesting)
            )
        } catch {
            fatalError("Could not create ModelContainer: \(error)")
        }
        if isUITesting {
            SampleData.seed(into: container.mainContext)
        }
    }

    var body: some Scene {
        WindowGroup {
            RootView()
        }
        .modelContainer(container)
    }
}
