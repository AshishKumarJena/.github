import Foundation
import WatchConnectivity

/// Watch-side WatchConnectivity session: requests refreshes and receives aircraft updates.
@MainActor
final class WatchConnectivityManager: NSObject, ObservableObject {
    @Published private(set) var aircraft: [Aircraft] = []
    @Published private(set) var lastFetchedAt: Date?
    @Published private(set) var statusMessage = "Connecting to iPhone…"
    @Published private(set) var lastError: String?
    @Published private(set) var isPhoneReachable = false
    @Published private(set) var isRefreshing = false
    @Published private(set) var locationAuthorizedOnPhone = true

    private var session: WCSession?

    override init() {
        super.init()

        guard WCSession.isSupported() else {
            statusMessage = "WatchConnectivity unavailable."
            return
        }

        let session = WCSession.default
        self.session = session
        session.delegate = self
        session.activate()
    }

    func requestRefresh() {
        guard let session, session.activationState == .activated else {
            statusMessage = "iPhone link not ready."
            lastError = "Open Plane Spotter on iPhone."
            return
        }

        isRefreshing = true
        statusMessage = "Refreshing…"
        lastError = nil

        let message: [String: Any] = [
            ConnectivityMessageKey.type: ConnectivityMessageType.requestRefresh.rawValue
        ]

        if session.isReachable {
            session.sendMessage(message, replyHandler: nil) { [weak self] error in
                Task { @MainActor in
                    self?.isRefreshing = false
                    self?.lastError = error.localizedDescription
                    self?.statusMessage = "Could not reach iPhone."
                }
            }
        } else {
            session.transferUserInfo(message)
            statusMessage = "iPhone unreachable — queued refresh."
            // transferUserInfo is fire-and-forget; clear spinner shortly
            Task {
                try? await Task.sleep(nanoseconds: 1_500_000_000)
                if isRefreshing {
                    isRefreshing = false
                }
            }
        }
    }

    private func handleMessage(_ message: [String: Any]) {
        guard let typeRaw = message[ConnectivityMessageKey.type] as? String,
              let type = ConnectivityMessageType(rawValue: typeRaw) else { return }

        switch type {
        case .aircraftUpdate:
            guard let data = message[ConnectivityMessageKey.aircraft] as? Data,
                  let payload = try? JSONDecoder().decode(AircraftUpdatePayload.self, from: data) else {
                lastError = "Could not decode aircraft update."
                isRefreshing = false
                return
            }
            aircraft = payload.aircraft
            lastFetchedAt = payload.fetchedAt
            isRefreshing = false
            lastError = nil
            statusMessage = payload.aircraft.isEmpty
                ? "No aircraft nearby."
                : "\(payload.aircraft.count) nearby"
        case .statusUpdate:
            guard let data = message[ConnectivityMessageKey.status] as? Data,
                  let payload = try? JSONDecoder().decode(BridgeStatusPayload.self, from: data) else { return }
            locationAuthorizedOnPhone = payload.locationAuthorized
            if let message = payload.message {
                statusMessage = message
            }
            if let lastFetchAt = payload.lastFetchAt {
                lastFetchedAt = lastFetchAt
            }
        case .error:
            if let text = message[ConnectivityMessageKey.error] as? String {
                lastError = text
                statusMessage = text
            }
            isRefreshing = false
        case .requestRefresh:
            break
        }
    }
}

extension WatchConnectivityManager: WCSessionDelegate {
    nonisolated func session(
        _ session: WCSession,
        activationDidCompleteWith activationState: WCSessionActivationState,
        error: Error?
    ) {
        Task { @MainActor in
            isPhoneReachable = session.isReachable
            if let error {
                lastError = error.localizedDescription
                statusMessage = "iPhone required"
            } else if activationState == .activated {
                statusMessage = session.isReachable ? "iPhone connected" : "Open app on iPhone"
            }
        }
    }

    nonisolated func sessionReachabilityDidChange(_ session: WCSession) {
        Task { @MainActor in
            isPhoneReachable = session.isReachable
            if session.isReachable {
                statusMessage = "iPhone connected"
            }
        }
    }

    nonisolated func session(_ session: WCSession, didReceiveMessage message: [String: Any]) {
        Task { @MainActor in
            handleMessage(message)
        }
    }

    nonisolated func session(_ session: WCSession, didReceiveUserInfo userInfo: [String: Any] = [:]) {
        Task { @MainActor in
            handleMessage(userInfo)
        }
    }
}
