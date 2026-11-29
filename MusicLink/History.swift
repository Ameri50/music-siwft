import Foundation

struct HistoryEntry: Codable, Identifiable {
    var id: String { url }
    let url: String
    let kind: String
    let name: String
    let artists: [String]
    let coverUrl: String
    let source: String
    let at: Date
}

enum HistoryStore {
    private static let key = "musiclink-history-v1"
    private static let max = 10

    static func load() -> [HistoryEntry] {
        guard let data = UserDefaults.standard.data(forKey: key),
              let entries = try? JSONDecoder().decode([HistoryEntry].self, from: data)
        else { return [] }
        return Array(entries.prefix(max))
    }

    static func push(_ entry: HistoryEntry, into entries: [HistoryEntry]) -> [HistoryEntry] {
        var next = entries.filter { $0.url != entry.url }
        next.insert(entry, at: 0)
        next = Array(next.prefix(max))
        if let data = try? JSONEncoder().encode(next) {
            UserDefaults.standard.set(data, forKey: key)
        }
        return next
    }

    static func clear() {
        UserDefaults.standard.removeObject(forKey: key)
    }
}