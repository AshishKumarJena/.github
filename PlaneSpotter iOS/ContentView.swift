import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var locationManager: LocationManager
    @EnvironmentObject private var connectivity: PhoneConnectivityManager

    var body: some View {
        NavigationStack {
            List {
                Section("Watch bridge") {
                    LabeledContent("Watch reachable", value: connectivity.isWatchReachable ? "Yes" : "No")
                    LabeledContent("Watch app installed", value: connectivity.isWatchAppInstalled ? "Yes" : "No")
                    LabeledContent("Aircraft", value: "\(connectivity.aircraftCount)")
                    if let lastFetchAt = connectivity.lastFetchAt {
                        LabeledContent("Last fetch", value: lastFetchAt.formatted(date: .omitted, time: .standard))
                    } else {
                        LabeledContent("Last fetch", value: "Never")
                    }
                }

                Section("Location") {
                    LabeledContent("Permission", value: locationLabel)
                    if let location = locationManager.location {
                        LabeledContent(
                            "Coordinates",
                            value: String(
                                format: "%.4f, %.4f",
                                location.coordinate.latitude,
                                location.coordinate.longitude
                            )
                        )
                    }
                }

                Section("Status") {
                    Text(connectivity.statusMessage)
                        .foregroundStyle(.secondary)
                }

                if !connectivity.latestAircraft.isEmpty {
                    Section("Nearby preview") {
                        ForEach(connectivity.latestAircraft.prefix(8)) { aircraft in
                            VStack(alignment: .leading, spacing: 2) {
                                Text(aircraft.displayName)
                                    .font(.headline)
                                Text("\(aircraft.formattedAltitude) · \(aircraft.formattedSpeed) · \(aircraft.formattedDistance)")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                }
            }
            .navigationTitle("Plane Spotter")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        Task { await connectivity.refresh() }
                    } label: {
                        if connectivity.isRefreshing {
                            ProgressView()
                        } else {
                            Label("Refresh", systemImage: "arrow.clockwise")
                        }
                    }
                    .disabled(connectivity.isRefreshing)
                }
            }
            .onAppear {
                locationManager.requestPermissionIfNeeded()
            }
        }
    }

    private var locationLabel: String {
        switch locationManager.authorizationStatus {
        case .authorizedAlways, .authorizedWhenInUse:
            return "Allowed"
        case .denied, .restricted:
            return "Denied"
        case .notDetermined:
            return "Not asked"
        @unknown default:
            return "Unknown"
        }
    }
}

#Preview {
    let location = LocationManager()
    return ContentView()
        .environmentObject(location)
        .environmentObject(PhoneConnectivityManager(locationManager: location))
}
