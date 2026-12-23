import SwiftUI
import SwiftData

@main
struct GymLogApp: App {
    @AppStorage("darkMode") private var darkMode = true
    var body: some Scene {
        WindowGroup {
            ContentView()
                // Creates the local SwiftData store on the device.
                // No cloud, no account, no network.
                .modelContainer(for: DailyWorkoutRecord.self)
                .preferredColorScheme(darkMode ? .dark : .light)
        }
    }
}