import Foundation

@MainActor
final class HistoryStore: ObservableObject {
    @Published private(set) var records: [CleanupRecord] = []
    @Published private(set) var scans: [ScanActivityRecord] = []

    private let defaults: UserDefaults
    private let key = "cleanupHistoryV1"
    private let scanKey = "scanActivityV1"
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        load()
    }

    func add(_ record: CleanupRecord) {
        records.insert(record, at: 0)
        records = Array(records.prefix(100))
        persist()
    }

    func addScan(_ record: ScanActivityRecord) {
        scans.insert(record, at: 0)
        scans = Array(scans.prefix(100))
        persistScans()
    }

    func clear() {
        records = []
        scans = []
        defaults.removeObject(forKey: key)
        defaults.removeObject(forKey: scanKey)
    }

    private func load() {
        if let data = defaults.data(forKey: key),
           let decoded = try? decoder.decode([CleanupRecord].self, from: data) {
            records = decoded
        }
        if let data = defaults.data(forKey: scanKey),
           let decoded = try? decoder.decode([ScanActivityRecord].self, from: data) {
            scans = decoded
        }
    }

    private func persist() {
        if let data = try? encoder.encode(records) { defaults.set(data, forKey: key) }
    }

    private func persistScans() {
        if let data = try? encoder.encode(scans) { defaults.set(data, forKey: scanKey) }
    }
}
