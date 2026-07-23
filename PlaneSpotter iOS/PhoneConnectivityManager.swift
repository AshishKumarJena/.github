import Foundation
import WatchConnectivity

/// iPhone-side WatchConnectivity session: fetches aircraft and pushes updates to the Watch.
@MainActor
final class PhoneConnectivityManager: NSObject, ObservableObject {
    @Published private(set) var isWatchReachable = false
    @Published private(set) var isWatchAppInstalled = false
    @Published private(set) var lastFetchAt: Date?
    @Published private(set) var aircraftCount = 0
    @Published private(set) var statusMessage = "Waiting for Watch…"
    @Published private(set) var latestAircraft: [Aircraft] = []
    @Published private(set) var isRefreshing = false

    private let locationManager: LocationManager
    private let openSky = OpenSkyClient.shared
    private var session: WCSession?

    init(locationManager: LocationManager) {
        self.locationManager = locationManager
        super.init()

        guard WCSession.isSupported() else {
            statusMessage = "WatchConnectivity is not supported on this device."
            return
        }

        let session = WCSession.default
        self.session = session
        session.delegate = self
        session.activate()
    }

    func refreshFromWatchRequest() async {
        await refresh(triggeredByWatch: true)
    }

    func refresh(triggeredByWatch: Bool = false) async {
        guard !isRefreshing else { return }
        isRefreshing = true
        defer { isRefreshing = false }

        locationManager.requestPermissionIfNeeded()

        do {
            let location = try await locationManager.currentLocation()
            let aircraft = try await openSky.fetchNearby(around: location)
            latestAircraft = aircraft
            aircraftCount = aircraft.count
            lastFetchAt = Date()
            statusMessage = aircraft.isEmpty
                ? "No aircraft nearby right now."
                : "Found \(aircraft.count) aircraft nearby."

            sendAircraftUpdate(aircraft, location: location)
        } catch OpenSkyError.throttled {
            statusMessage = OpenSkyError.throttled.localizedDescription
            sendStatus()
        } catch {
            statusMessage = error.localizedDescription
            sendError(error.localizedDescription)
        }
    }

    private func sendAircraftUpdate(_ aircraft: [Aircraft], location: CLLocation) {
        let payload = AircraftUpdatePayload(
            aircraft: aircraft,
            fetchedAt: Date(),
            userLatitude: location.coordinate.latitude,
            userLongitude: location.coordinate.longitude
        )

        guard let data = try? JSONEncoder().encode(payload) else { return }

        let message: [String: Any] = [
            ConnectivityMessageKey.type: ConnectivityMessageType.aircraftUpdate.rawValue,
            ConnectivityMessageKey.aircraft: data,
            ConnectivityMessageKey.fetchedAt: payload.fetchedAt.timeIntervalSince1970,
            ConnectivityMessageKey.count: aircraft.count
        ]

        transfer(message)
        sendStatus()
    }

    private func sendStatus() {
        let payload = BridgeStatusPayload(
            isReachable: isWatchReachable,
            locationAuthorized: locationManager.isAuthorized,
            lastFetchAt: lastFetchAt,
            aircraftCount: aircraftCount,
            message: statusMessage
        )

        guard let data = try? JSONEncoder().encode(payload) else { return }

        let message: [String: Any] = [
            ConnectivityMessageKey.type: ConnectivityMessageType.statusUpdate.rawValue,
            ConnectivityMessageKey.status: data
        ]
        transfer(message)
    }

    private func sendError(_ text: String) {
        let message: [String: Any] = [
            ConnectivityMessageKey.type: ConnectivityMessageType.error.rawValue,
            ConnectivityMessageKey.error: text
        ]
        transfer(message)
        sendStatus()
    }

    private func transfer(_ message: [String: Any]) {
        guard let session, session.activationState == .activated else { return }

        if session.isReachable {
            session.sendMessage(message, replyHandler: nil) { [weak self] error in
                Task { @MainActor in
                    self?.statusMessage = "Watch send failed: \(error.localizedDescription)"
                }
            }
        } else {
            session.transferUserInfo(message)
        }
    }
}

extension PhoneConnectivityManager: WCSessionDelegate {
    nonisolated func session(
        _ session: WCSession,
        activationDidCompleteWith activationState: WCSessionActivationState,
        error: Error?
    ) {
        Task { @MainActor in
            isWatchAppInstalled = session.isWatchAppInstalled
            isWatchReachable = session.isReachable
            if let error {
                statusMessage = error.localizedDescription
            } else if activationState == .activated {
                statusMessage = session.isWatchAppInstalled
                    ? "Ready — open Plane Spotter on your Watch."
                    : "Install the Watch app from the Watch app on iPhone."
                sendStatus()
            }
        }
    }

    nonisolated func sessionDidBecomeInactive(_ session: WCSession) {}

    nonisolated func sessionDidDeactivate(_ session: WCSession) {
        session.activate()
    }

    nonisolated func sessionReachabilityDidChange(_ session: WCSession) {
        Task { @MainActor in
            isWatchReachable = session.isReachable
            sendStatus()
        }
    }

    nonisolated func session(_ session: WCSession, didReceiveMessage message: [String: Any]) {
        Task { @MainActor in
            guard
                let type = message[ConnectivityMessageKey.type] as? String,
                type == ConnectivityMessageType.requestRefresh.rawValue
            else { return }
            await refreshFromWatchRequest()
        }
    }

    nonisolated func session(_ session: WCSession, didReceiveUserInfo userInfo: [String: Any] = [:]) {
        Task { @MainActor in
            guard
                let type = userInfo[ConnectivityMessageKey.type] as? String,
                type == ConnectivityMessageType.requestRefresh.rawValue
            else { return }
            await refreshFromWatchRequest()
        }
    }
}
