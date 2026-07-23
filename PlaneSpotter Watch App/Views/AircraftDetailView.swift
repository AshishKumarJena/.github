import SwiftUI

struct AircraftDetailView: View {
    @EnvironmentObject private var logStore: SpottingLogStore
    let aircraft: Aircraft

    @State private var didSpot = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 10) {
                Text(aircraft.displayName)
                    .font(.title3.weight(.semibold))

                Text(aircraft.originCountry)
                    .font(.caption)
                    .foregroundStyle(.secondary)

                Grid(alignment: .leading, horizontalSpacing: 12, verticalSpacing: 8) {
                    detailRow("Altitude", aircraft.formattedAltitude)
                    detailRow("Speed", aircraft.formattedSpeed)
                    detailRow("Heading", aircraft.formattedHeading)
                    detailRow("Distance", aircraft.formattedDistance)
                    detailRow("Bearing", aircraft.compassDirection)
                    detailRow("ICAO", aircraft.icao24.uppercased())
                    if let verticalRate = aircraft.verticalRate {
                        detailRow("V/S", String(format: "%+.0f m/s", verticalRate))
                    }
                    if let latitude = aircraft.latitude, let longitude = aircraft.longitude {
                        detailRow("Lat", String(format: "%.3f", latitude))
                        detailRow("Lon", String(format: "%.3f", longitude))
                    }
                    detailRow("Status", aircraft.onGround ? "On ground" : "Airborne")
                }

                Button {
                    logStore.add(aircraft)
                    didSpot = true
                } label: {
                    Label(didSpot || logStore.contains(icao24: aircraft.icao24) ? "Spotted" : "Spot", systemImage: "plus.circle.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .disabled(didSpot)
                .padding(.top, 6)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 4)
        }
        .navigationTitle("Aircraft")
    }

    @ViewBuilder
    private func detailRow(_ title: String, _ value: String) -> some View {
        GridRow {
            Text(title)
                .font(.caption2)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.caption.weight(.medium))
        }
    }
}

#Preview {
    NavigationStack {
        AircraftDetailView(
            aircraft: Aircraft(
                icao24: "abc123",
                callsign: "UAL123",
                originCountry: "United States",
                longitude: -122.3,
                latitude: 37.6,
                baroAltitude: 3500,
                onGround: false,
                velocity: 120,
                trueTrack: 275,
                verticalRate: -5,
                distanceMeters: 8200,
                bearingDegrees: 40
            )
        )
        .environmentObject(SpottingLogStore())
    }
}
