import Foundation

/// A live aircraft state derived from OpenSky ADS-B data.
struct Aircraft: Identifiable, Codable, Hashable, Sendable {
    var id: String { icao24 }

    /// ICAO 24-bit address (hex).
    let icao24: String
    /// Callsign / flight number when available.
    let callsign: String?
    let originCountry: String
    let longitude: Double?
    let latitude: Double?
    /// Barometric altitude in meters.
    let baroAltitude: Double?
    let onGround: Bool
    /// Ground speed in m/s.
    let velocity: Double?
    /// True track in degrees (0–360).
    let trueTrack: Double?
    /// Vertical rate in m/s.
    let verticalRate: Double?
    /// Distance from the user in meters (computed on iPhone).
    let distanceMeters: Double?
    /// Bearing from the user in degrees (computed on iPhone).
    let bearingDegrees: Double?

    var displayName: String {
        if let callsign, !callsign.trimmingCharacters(in: .whitespaces).isEmpty {
            return callsign.trimmingCharacters(in: .whitespaces)
        }
        return icao24.uppercased()
    }

    var altitudeFeet: Int? {
        guard let baroAltitude else { return nil }
        return Int((baroAltitude * 3.28084).rounded())
    }

    var speedKnots: Int? {
        guard let velocity else { return nil }
        return Int((velocity * 1.94384).rounded())
    }

    var distanceKilometers: Double? {
        guard let distanceMeters else { return nil }
        return distanceMeters / 1000.0
    }

    var formattedDistance: String {
        guard let km = distanceKilometers else { return "—" }
        if km < 10 {
            return String(format: "%.1f km", km)
        }
        return String(format: "%.0f km", km)
    }

    var formattedAltitude: String {
        guard let altitudeFeet else { return onGround ? "GND" : "—" }
        return "\(altitudeFeet) ft"
    }

    var formattedSpeed: String {
        guard let speedKnots else { return "—" }
        return "\(speedKnots) kt"
    }

    var formattedHeading: String {
        guard let trueTrack else { return "—" }
        return String(format: "%.0f°", trueTrack)
    }

    var compassDirection: String {
        guard let bearingDegrees else { return "—" }
        let directions = ["N", "NE", "E", "SE", "S", "SW", "W", "NW"]
        let index = Int(((bearingDegrees + 22.5).truncatingRemainder(dividingBy: 360)) / 45.0)
        return directions[max(0, min(directions.count - 1, index))]
    }
}
