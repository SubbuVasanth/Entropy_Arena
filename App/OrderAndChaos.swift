import SwiftUI

@main
struct OrderAndChaosApp: App {
    @StateObject private var appState = AppState.shared

    var body: some Scene {
        WindowGroup {
            NavigationStack {
                DashboardView()
            }
            .environmentObject(appState)
        }
    }
}
