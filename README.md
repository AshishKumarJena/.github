# Plane Spotter

Apple Watch plane-spotting app with a lightweight iPhone companion. The Watch shows live nearby aircraft and lets you save spots to a local log. The iPhone handles GPS and OpenSky Network ADS-B fetches, then sends results to the Watch over WatchConnectivity.

## Requirements

- macOS with Xcode 15+
- iOS 17+ / watchOS 10+
- Paired iPhone + Apple Watch (or Simulator pair)
- Network access to [OpenSky Network](https://opensky-network.org/)

## Open in Xcode

1. Open `PlaneSpotter.xcodeproj`.
2. Select your Development Team on both **PlaneSpotter** and **PlaneSpotter Watch App** targets.
3. Choose the **PlaneSpotter** scheme.
4. Run on a paired iPhone + Watch (device or simulator).

## How it works

1. Open **Plane Spotter** on iPhone and allow location access.
2. Open **Plane Spotter** on Apple Watch.
3. Tap **Refresh** on the Watch (or wait for the automatic first request).
4. The iPhone queries OpenSky for aircraft in a ~30 km box around you and pushes the list to the Watch.
5. Open an aircraft and tap **Spot** to save it to the local Watch log.
6. Swipe to the **Log** page to review past spots.

## Project layout

| Path | Role |
|------|------|
| `PlaneSpotter/Shared/` | Shared models + WatchConnectivity payload types |
| `PlaneSpotter iOS/` | Location, OpenSky client, phone bridge UI |
| `PlaneSpotter Watch App/` | Nearby list, detail, spotting log |
| `PlaneSpotter.xcodeproj/` | Xcode project |

## OpenSky notes

- Uses anonymous `GET /api/states/all` with a bounding box.
- Client-side throttle is ~12 seconds between fetches to reduce rate-limit risk.
- Anonymous OpenSky quotas are limited; if you see HTTP 429, wait and retry.
- Optional authenticated OpenSky credentials are not wired up in v1.

## Simulator tips

- Set a **Custom Location** on the iPhone Simulator (Features → Location) near an airport for useful results.
- Keep both the iPhone and Watch apps running so WatchConnectivity stay reachable.
- Simulator ADS-B results depend on OpenSky coverage for the simulated coordinates.

## Out of scope (v1)

- FlightAware / paid flight APIs
- Airline logos
- Complications
- Push notifications
- iCloud / account sync
