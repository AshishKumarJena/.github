import SwiftUI

struct NearbyListView: View {
    @EnvironmentObject private var connectivity: WatchConnectivityManager

    var body: some View {
        NavigationStack {
            Group {
                if connectivity.aircraft.isEmpty {
                    emptyState
                } else {
                    List(connectivity.aircraft) { aircraft in
                        NavigationLink {
                            AircraftDetailView(aircraft: aircraft)
                        } label: {
                            AircraftRow(aircraft: aircraft)
                        }
                    }
                }
            }
            .navigationTitle("Nearby")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        connectivity.requestRefresh()
                    } label: {
                        if connectivity.isRefreshing {
                            ProgressView()
                        } else {
                            Image(systemName: "arrow.clockwise")
                        }
                    }
                    .disabled(connectivity.isRefreshing)
                }
            }
            .onAppear {
                if connectivity.aircraft.isEmpty {
                    connectivity.requestRefresh()
                }
            }
        }
    }

    @ViewBuilder
    private var emptyState: some View {
        VStack(spacing: 8) {
            Image(systemName: emptyIcon)
                .font(.title2)
            Text(emptyTitle)
                .font(.headline)
                .multilineTextAlignment(.center)
            Text(connectivity.lastError ?? connectivity.statusMessage)
                .font(.caption2)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            Button("Refresh") {
                connectivity.requestRefresh()
            }
            .buttonStyle(.borderedProminent)
            .disabled(connectivity.isRefreshing)
        }
        .padding(.horizontal, 8)
    }

    private var emptyIcon: String {
        if !connectivity.locationAuthorizedOnPhone {
            return "location.slash"
        }
        if !connectivity.isPhoneReachable {
            return "iphone.slash"
        }
        return "airplane"
    }

    private var emptyTitle: String {
        if !connectivity.locationAuthorizedOnPhone {
            return "Location denied"
        }
        if !connectivity.isPhoneReachable {
            return "iPhone required"
        }
        return "No planes yet"
    }
}

private struct AircraftRow: View {
    let aircraft: Aircraft

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack {
                Text(aircraft.displayName)
                    .font(.headline)
                Spacer()
                Text(aircraft.compassDirection)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            Text("\(aircraft.formattedAltitude) · \(aircraft.formattedSpeed)")
                .font(.caption2)
                .foregroundStyle(.secondary)
            Text(aircraft.formattedDistance)
                .font(.caption2)
                .foregroundStyle(.tertiary)
        }
        .padding(.vertical, 2)
    }
}

#Preview {
    NearbyListView()
        .environmentObject(WatchConnectivityManager())
        .environmentObject(SpottingLogStore())
}
