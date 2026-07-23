import SwiftUI

@main
struct PlaneSpotterWatchApp: App {
    @StateObject private var connectivity = WatchConnectivityManager()
    @StateObject private var logStore = SpottingLogStore()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(connectivity)
                .environmentObject(logStore)
        }
    }
}
