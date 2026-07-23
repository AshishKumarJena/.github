import SwiftUI

struct SpottingLogView: View {
    @EnvironmentObject private var logStore: SpottingLogStore

    var body: some View {
        NavigationStack {
            Group {
                if logStore.entries.isEmpty {
                    VStack(spacing: 8) {
                        Image(systemName: "book")
                            .font(.title2)
                        Text("No spots yet")
                            .font(.headline)
                        Text("Open a nearby plane and tap Spot.")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .padding(.horizontal, 8)
                } else {
                    List {
                        ForEach(logStore.entries) { entry in
                            VStack(alignment: .leading, spacing: 2) {
                                Text(entry.displayName)
                                    .font(.headline)
                                Text(entry.spottedAt.formatted(date: .abbreviated, time: .shortened))
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                                HStack(spacing: 6) {
                                    if let altitude = entry.altitudeFeet {
                                        Text("\(altitude) ft")
                                    }
                                    if let speed = entry.speedKnots {
                                        Text("\(speed) kt")
                                    }
                                    if let distance = entry.distanceMeters {
                                        Text(String(format: "%.1f km", distance / 1000))
                                    }
                                }
                                .font(.caption2)
                                .foregroundStyle(.tertiary)
                            }
                            .padding(.vertical, 2)
                        }
                        .onDelete(perform: logStore.delete)
                    }
                }
            }
            .navigationTitle("Log")
        }
    }
}

#Preview {
    SpottingLogView()
        .environmentObject(SpottingLogStore())
}
