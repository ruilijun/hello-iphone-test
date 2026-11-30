import SwiftUI

@main
struct StreakTimerApp: App {
    @StateObject private var store = StreakStore()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(store)
        }
    }
}
