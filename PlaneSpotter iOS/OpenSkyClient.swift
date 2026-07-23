import CoreLocation
import Foundation

/// Fetches live ADS-B states from the OpenSky Network public API.
actor OpenSkyClient {
    static let shared = OpenSkyClient()

    /// Approximate half-width of the query box (~30 km).
    private let boxHalfDegrees = 0.27
    private let session: URLSession
    private var lastFetchAt: Date?
    private let minimumInterval: TimeInterval = 12

    init(session: URLSession = .shared) {
        self.session = session
    }

    func fetchNearby(around location: CLLocation) async throws -> [Aircraft] {
        if let lastFetchAt, Date().timeIntervalSince(lastFetchAt) < minimumInterval {
            throw OpenSkyError.throttled
        }

        let lat = location.coordinate.latitude
        let lon = location.coordinate.longitude
        let lamin = lat - boxHalfDegrees
        let lamax = lat + boxHalfDegrees
        let lomin = lon - boxHalfDegrees
        let lomax = lon + boxHalfDegrees

        var components = URLComponents(string: "https://opensky-network.org/api/states/all")!
        components.queryItems = [
            URLQueryItem(name: "lamin", value: String(lamin)),
            URLQueryItem(name: "lomin", value: String(lomin)),
            URLQueryItem(name: "lamax", value: String(lamax)),
            URLQueryItem(name: "lomax", value: String(lomax))
        ]

        guard let url = components.url else {
            throw OpenSkyError.invalidURL
        }

        var request = URLRequest(url: url)
        request.timeoutInterval = 20
        request.setValue("PlaneSpotter/1.0", forHTTPHeaderField: "User-Agent")

        let (data, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse else {
            throw OpenSkyError.invalidResponse
        }

        switch http.statusCode {
        case 200:
            break
        case 429:
            throw OpenSkyError.rateLimited
        default:
            throw OpenSkyError.httpStatus(http.statusCode)
        }

        let decoded = try JSONDecoder().decode(OpenSkyResponse.self, from: data)
        lastFetchAt = Date()

        return decoded.states
            .compactMap { OpenSkyStateMapper.map($0, userLocation: location) }
            .sorted { ($0.distanceMeters ?? .greatestFiniteMagnitude) < ($1.distanceMeters ?? .greatestFiniteMagnitude) }
    }
}

enum OpenSkyError: LocalizedError {
    case invalidURL
    case invalidResponse
    case httpStatus(Int)
    case rateLimited
    case throttled
    case decodingFailed

    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "Could not build OpenSky request."
        case .invalidResponse:
            return "Invalid response from OpenSky."
        case .httpStatus(let code):
            return "OpenSky returned HTTP \(code)."
        case .rateLimited:
            return "OpenSky rate limit hit. Try again shortly."
        case .throttled:
            return "Refresh throttled to protect OpenSky rate limits."
        case .decodingFailed:
            return "Could not decode OpenSky aircraft data."
        }
    }
}

/// OpenSky `/states/all` JSON envelope.
struct OpenSkyResponse: Decodable {
    let time: Int?
    let states: [[OpenSkyValue?]]

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        time = try container.decodeIfPresent(Int.self, forKey: .time)
        states = try container.decodeIfPresent([[OpenSkyValue?]].self, forKey: .states) ?? []
    }

    private enum CodingKeys: String, CodingKey {
        case time, states
    }
}

/// Heterogeneous OpenSky state array element.
enum OpenSkyValue: Decodable {
    case string(String)
    case number(Double)
    case bool(Bool)
    case null

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        if container.decodeNil() {
            self = .null
        } else if let value = try? container.decode(Bool.self) {
            self = .bool(value)
        } else if let value = try? container.decode(Double.self) {
            self = .number(value)
        } else if let value = try? container.decode(String.self) {
            self = .string(value)
        } else {
            self = .null
        }
    }

    var stringValue: String? {
        if case .string(let value) = self { return value }
        return nil
    }

    var doubleValue: Double? {
        if case .number(let value) = self { return value }
        return nil
    }

    var boolValue: Bool? {
        if case .bool(let value) = self { return value }
        return nil
    }
}

enum OpenSkyStateMapper {
    /// OpenSky state vector indices:
    /// 0 icao24, 1 callsign, 2 origin_country, 5 lon, 6 lat, 7 baro_altitude,
    /// 8 on_ground, 9 velocity, 10 true_track, 11 vertical_rate
    static func map(_ state: [OpenSkyValue?], userLocation: CLLocation) -> Aircraft? {
        guard state.count > 11 else { return nil }

        let icao24 = state[0]?.stringValue?.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let icao24, !icao24.isEmpty else { return nil }

        let callsign = state[1]?.stringValue?.trimmingCharacters(in: .whitespacesAndNewlines)
        let originCountry = state[2]?.stringValue ?? "Unknown"
        let longitude = state[5]?.doubleValue
        let latitude = state[6]?.doubleValue
        let baroAltitude = state[7]?.doubleValue
        let onGround = state[8]?.boolValue ?? false
        let velocity = state[9]?.doubleValue
        let trueTrack = state[10]?.doubleValue
        let verticalRate = state[11]?.doubleValue

        var distance: Double?
        var bearing: Double?

        if let latitude, let longitude {
            let planeLocation = CLLocation(latitude: latitude, longitude: longitude)
            distance = userLocation.distance(from: planeLocation)
            bearing = Self.bearing(from: userLocation.coordinate, to: planeLocation.coordinate)
        }

        return Aircraft(
            icao24: icao24.lowercased(),
            callsign: (callsign?.isEmpty == false) ? callsign : nil,
            originCountry: originCountry,
            longitude: longitude,
            latitude: latitude,
            baroAltitude: baroAltitude,
            onGround: onGround,
            velocity: velocity,
            trueTrack: trueTrack,
            verticalRate: verticalRate,
            distanceMeters: distance,
            bearingDegrees: bearing
        )
    }

    static func bearing(from: CLLocationCoordinate2D, to: CLLocationCoordinate2D) -> Double {
        let lat1 = from.latitude * .pi / 180
        let lat2 = to.latitude * .pi / 180
        let dLon = (to.longitude - from.longitude) * .pi / 180

        let y = sin(dLon) * cos(lat2)
        let x = cos(lat1) * sin(lat2) - sin(lat1) * cos(lat2) * cos(dLon)
        let theta = atan2(y, x) * 180 / .pi
        return (theta + 360).truncatingRemainder(dividingBy: 360)
    }
}
