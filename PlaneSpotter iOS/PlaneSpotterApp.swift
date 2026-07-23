import SwiftUI

@main
struct PlaneSpotterApp: App {
    @StateObject private var locationManager: LocationManager
    @StateObject private var connectivity: PhoneConnectivityManager

    init() {
        let location = LocationManager()
        _locationManager = StateObject(wrappedValue: location)
        _connectivity = StateObject(wrappedValue: PhoneConnectivityManager(locationManager: location))
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(locationManager)
                .environmentObject(connectivity)
        }
    }
}
