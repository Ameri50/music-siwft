import Foundation

struct Resolved: Decodable {
    let source: String
    let warning: String?
    let item: Item

    var isYouTube: Bool { source == "youtube" || item.kind == "video" }
}

struct Item: Decodable {
    let kind: String
    let id: String
    let name: String
    let artists: [String]
    let owner: String
    let releaseDate: String
    let releaseYear: String
    let totalTracks: Int
    let label: String
    let coverUrl: String
    let spotifyUrl: String
    let tracks: [Track]
    let albumName: String?

    private enum CodingKeys: String, CodingKey {
        case kind, id, name, artists, owner, releaseDate, releaseYear
        case totalTracks, label, coverUrl, spotifyUrl, tracks, albumName
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        kind = (try? c.decode(String.self, forKey: .kind)) ?? ""
        id = (try? c.decode(String.self, forKey: .id)) ?? ""
        name = (try? c.decode(String.self, forKey: .name)) ?? ""
        artists = (try? c.decode([String].self, forKey: .artists)) ?? []
        owner = (try? c.decode(String.self, forKey: .owner)) ?? ""
        releaseDate = (try? c.decode(String.self, forKey: .releaseDate)) ?? ""
        releaseYear = (try? c.decode(String.self, forKey: .releaseYear)) ?? ""
        totalTracks = (try? c.decode(Int.self, forKey: .totalTracks)) ?? 0
        label = (try? c.decode(String.self, forKey: .label)) ?? ""
        coverUrl = (try? c.decode(String.self, forKey: .coverUrl)) ?? ""
        spotifyUrl = (try? c.decode(String.self, forKey: .spotifyUrl)) ?? ""
        tracks = (try? c.decode([Track].self, forKey: .tracks)) ?? []
        albumName = try? c.decodeIfPresent(String.self, forKey: .albumName)
    }
}

struct Track: Decodable, Identifiable {
    let id: String
    let name: String
    let artists: [String]
    let durationMs: Int
    let trackNumber: Int?
    let spotifyUrl: String
}

enum Format {
    static func kind(_ kind: String) -> String {
        switch kind {
        case "album": return "Álbum"
        case "playlist": return "Playlist"
        case "track": return "Canción"
        case "video": return "Video"
        default: return "Contenido"
        }
    }

    static func duration(ms: Int) -> String {
        let total = ms / 1000
        let hours = total / 3600
        let minutes = (total % 3600) / 60
        if hours > 0 { return "\(hours) h \(minutes) min" }
        if minutes > 0 { return "\(minutes) min" }
        return "\(total) s"
    }

    static func csv(for result: Resolved) -> String {
        var rows = ["#;Canción;Artistas;Duración;Enlace Spotify"]
        for (index, track) in result.item.tracks.enumerated() {
            let fields = [
                "\(track.trackNumber ?? index + 1)",
                track.name,
                track.artists.joined(separator: ", "),
                duration(ms: track.durationMs),
                track.spotifyUrl,
            ]
            rows.append(fields.map(escape).joined(separator: ";"))
        }
        return rows.joined(separator: "\n")
    }

    private static func escape(_ value: String) -> String {
        let needsQuotes = value.contains(";") || value.contains("\"") || value.contains("\n")
        let escaped = value.replacingOccurrences(of: "\"", with: "\"\"")
        return needsQuotes ? "\"\(escaped)\"" : escaped
    }

    static func csvFile(for result: Resolved) -> URL? {
        let safeName = result.item.name
            .replacingOccurrences(of: "/", with: "-")
            .replacingOccurrences(of: ":", with: "-")
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("\(safeName).csv")
        let csv = "\u{FEFF}" + self.csv(for: result)
        do {
            try csv.data(using: .utf8)?.write(to: url, options: .atomic)
            return url
        } catch {
            return nil
        }
    }
}