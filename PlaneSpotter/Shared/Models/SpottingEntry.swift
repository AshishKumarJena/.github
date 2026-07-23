import Foundation

/// A locally saved spotting record on the Watch.
struct SpottingEntry: Identifiable, Codable, Hashable, Sendable {
    let id: UUID
    let icao24: String
    let callsign: String?
    let originCountry: String
    let altitudeFeet: Int?
    let speedKnots: Int?
    let distanceMeters: Double?
    let latitude: Double?
    let longitude: Double?
    let spottedAt: Date
    var note: String?

    var displayName: String {
        if let callsign, !callsign.trimmingCharacters(in: .whitespaces).isEmpty {
            return callsign.trimmingCharacters(in: .whitespaces)
        }
        return icao24.uppercased()
    }

    init(from aircraft: Aircraft, note: String? = nil, spottedAt: Date = .now) {
        self.id = UUID()
        self.icao24 = aircraft.icao24
        self.callsign = aircraft.callsign
        self.originCountry = aircraft.originCountry
        self.altitudeFeet = aircraft.altitudeFeet
        self.speedKnots = aircraft.speedKnots
        self.distanceMeters = aircraft.distanceMeters
        self.latitude = aircraft.latitude
        self.longitude = aircraft.longitude
        self.spottedAt = spottedAt
        self.note = note
    }
}
