import Foundation
import UIKit

struct PlayerTarget: Identifiable {
    enum Content {
        case spotify(URL)
        case youtube(id: String)
    }

    let id = UUID()
    let title: String
    let subtitle: String
    let content: Content
    let appURL: URL?
    let isYouTube: Bool
}

enum PlayerLinks {
    static func embed(kind: String, id: String) -> URL? {
        guard !id.isEmpty else { return nil }
        return URL(string: "https://open.spotify.com/embed/\(kind)/\(id)?utm_source=generator&theme=0")
    }

    static func embed(trackID: String) -> URL? {
        embed(kind: "track", id: trackID)
    }

    static func appURL(item: Item, isYouTube: Bool) -> URL? {
        if isYouTube {
            return URL(string: "https://www.youtube.com/watch?v=\(item.id)")
        }
        switch item.kind {
        case "album", "playlist", "track":
            return URL(string: "spotify:\(item.kind):\(item.id)")
        default:
            return URL(string: item.spotifyUrl)
        }
    }

    static func appURL(trackID: String) -> URL? {
        URL(string: "spotify:track:\(trackID)")
    }

    static func loginURL(continuingTo destination: URL) -> URL {
        var components = URLComponents(string: "https://accounts.spotify.com/en/login")!
        components.queryItems = [URLQueryItem(name: "continue", value: destination.absoluteString)]
        return components.url ?? destination
    }

    static func player(for result: Resolved) -> PlayerTarget? {
        let item = result.item
        if result.isYouTube {
            guard !item.id.isEmpty else { return nil }
            return PlayerTarget(
                title: item.name,
                subtitle: item.artists.first ?? "YouTube",
                content: .youtube(id: item.id),
                appURL: appURL(item: item, isYouTube: true),
                isYouTube: true
            )
        }
        guard let embed = embed(kind: item.kind, id: item.id) else { return nil }
        return PlayerTarget(
            title: item.name,
            subtitle: item.artists.first ?? "Spotify",
            content: .spotify(embed),
            appURL: appURL(item: item, isYouTube: false),
            isYouTube: false
        )
    }

    static func player(for result: Resolved, track: Track) -> PlayerTarget? {
        guard let embed = embed(trackID: track.id) else { return nil }
        return PlayerTarget(
            title: track.name,
            subtitle: track.artists.first ?? result.item.name,
            content: .spotify(embed),
            appURL: appURL(trackID: track.id),
            isYouTube: false
        )
    }
}

enum Opener {
    static func open(_ url: URL) {
        UIApplication.shared.open(url)
    }

    static func openSpotifyOrWeb(_ url: URL) {
        if url.scheme == "spotify", UIApplication.shared.canOpenURL(url) {
            UIApplication.shared.open(url)
        } else if let web = webFallback(for: url) {
            UIApplication.shared.open(web)
        }
    }

    private static func webFallback(for url: URL) -> URL? {
        guard url.scheme == "spotify" else { return nil }
        let rest = url.absoluteString.replacingOccurrences(of: "spotify:", with: "")
        let parts = rest.split(separator: ":")
        guard parts.count == 2 else { return nil }
        return URL(string: "https://open.spotify.com/\(parts[0])/\(parts[1])")
    }
}