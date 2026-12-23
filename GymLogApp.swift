import SwiftUI
import SwiftData

@main
struct GymLogApp: App {
    @AppStorage("darkMode") private var darkMode = true
    var body: some Scene {
        WindowGroup {
            ContentView()
                // Creates the local SwiftData store; optional GitHub sync is
                // handled separately so local saves work offline.
                .modelContainer(for: DailyWorkoutRecord.self)
                .preferredColorScheme(darkMode ? .dark : .light)
        }
    }
}