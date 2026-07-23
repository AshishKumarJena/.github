import Foundation

/// Persists spotting log entries locally on the Watch.
@MainActor
final class SpottingLogStore: ObservableObject {
    @Published private(set) var entries: [SpottingEntry] = []

    private let fileURL: URL
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    init(filename: String = "spotting-log.json") {
        let folder = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        fileURL = folder.appendingPathComponent(filename)
        encoder.dateEncodingStrategy = .iso8601
        decoder.dateDecodingStrategy = .iso8601
        load()
    }

    func add(_ aircraft: Aircraft, note: String? = nil) {
        let entry = SpottingEntry(from: aircraft, note: note)
        entries.insert(entry, at: 0)
        save()
    }

    func delete(at offsets: IndexSet) {
        entries.remove(atOffsets: offsets)
        save()
    }

    func delete(_ entry: SpottingEntry) {
        entries.removeAll { $0.id == entry.id }
        save()
    }

    func contains(icao24: String) -> Bool {
        // Consider "already spotted recently" within the last hour for UX feedback
        let cutoff = Date().addingTimeInterval(-3600)
        return entries.contains { $0.icao24 == icao24 && $0.spottedAt >= cutoff }
    }

    private func load() {
        guard FileManager.default.fileExists(atPath: fileURL.path) else {
            entries = []
            return
        }
        do {
            let data = try Data(contentsOf: fileURL)
            entries = try decoder.decode([SpottingEntry].self, from: data)
                .sorted { $0.spottedAt > $1.spottedAt }
        } catch {
            entries = []
        }
    }

    private func save() {
        do {
            let data = try encoder.encode(entries)
            try data.write(to: fileURL, options: [.atomic])
        } catch {
            // Keep in-memory state even if disk write fails.
        }
    }
}
