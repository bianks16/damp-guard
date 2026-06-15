import Foundation

final class PersistenceManager {
    static let shared = PersistenceManager()

    private let fileName = "dampguard.json"
    private var pendingSave: DispatchWorkItem?

    private var fileURL: URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent(fileName)
    }

    private let encoder: JSONEncoder = {
        let e = JSONEncoder()
        e.dateEncodingStrategy = .iso8601
        e.outputFormatting = [.prettyPrinted]
        return e
    }()
    private let decoder: JSONDecoder = {
        let d = JSONDecoder()
        d.dateDecodingStrategy = .iso8601
        return d
    }()

    func load() -> AppData {
        guard FileManager.default.fileExists(atPath: fileURL.path),
              let data = try? Data(contentsOf: fileURL),
              let decoded = try? decoder.decode(AppData.self, from: data) else {
            return AppData()
        }
        return decoded
    }

    /// Debounced save — rapid edits coalesce into one disk write.
    func save(_ data: AppData) {
        pendingSave?.cancel()
        let work = DispatchWorkItem { [weak self] in self?.saveNow(data) }
        pendingSave = work
        DispatchQueue.global(qos: .utility).asyncAfter(deadline: .now() + 0.4, execute: work)
    }

    func saveNow(_ data: AppData) {
        pendingSave?.cancel()
        guard let encoded = try? encoder.encode(data) else { return }
        try? encoded.write(to: fileURL, options: [.atomic])
    }

    func flush(_ data: AppData) { saveNow(data) }

    /// Raw export for the Settings backup feature.
    func exportData(_ data: AppData) -> Data? { try? encoder.encode(data) }

    /// Write a temporary backup file and return its URL for the share sheet.
    func exportFileURL(_ data: AppData) -> URL? {
        guard let encoded = exportData(data) else { return nil }
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("DampGuard-backup.json")
        do { try encoded.write(to: url, options: [.atomic]); return url } catch { return nil }
    }
}
