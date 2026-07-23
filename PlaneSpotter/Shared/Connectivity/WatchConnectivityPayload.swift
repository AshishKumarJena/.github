import Foundation

/// Messages exchanged between iPhone and Watch over WatchConnectivity.
enum ConnectivityMessageKey {
    static let type = "type"
    static let aircraft = "aircraft"
    static let status = "status"
    static let error = "error"
    static let fetchedAt = "fetchedAt"
    static let count = "count"
}

enum ConnectivityMessageType: String, Codable {
    case requestRefresh
    case aircraftUpdate
    case statusUpdate
    case error
}

struct AircraftUpdatePayload: Codable, Sendable {
    let aircraft: [Aircraft]
    let fetchedAt: Date
    let userLatitude: Double?
    let userLongitude: Double?
}

struct BridgeStatusPayload: Codable, Sendable {
    let isReachable: Bool
    let locationAuthorized: Bool
    let lastFetchAt: Date?
    let aircraftCount: Int
    let message: String?
}
