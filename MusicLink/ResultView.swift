import SwiftUI
import UIKit

struct ResultView: View {
    let data: Resolved
    private let csvURL: URL?

    @State private var copied = false
    @State private var player: PlayerTarget?

    init(data: Resolved) {
        self.data = data
        self.csvURL = Format.csvFile(for: data)
    }

    private var item: Item { data.item }
    private var isYouTube: Bool { data.isYouTube }
    private var totalMs: Int { item.tracks.reduce(0) { $0 + $1.durationMs } }
    private var canShuffle: Bool { !isYouTube && item.kind != "track" && item.tracks.count > 1 }

    private var primaryTitle: String {
        if isYouTube { return "Reproducir video" }
        return item.kind == "track" ? "Escuchar la canción" : "Escuchar completo"
    }

    private var sourcePill: (String, String, Color) {
        if isYouTube { return ("YouTube", "play.rectangle.fill", Theme.youtube) }
        switch data.source {
        case "spotify", "spotify_embed":
            return ("Metadatos oficiales", "checkmark.seal", Theme.accent)
        case "musicbrainz":
            return ("MusicBrainz", "dot.radiowaves.left.and.right", Color(red: 0.95, green: 0.75, blue: 0.35))
        case "deezer":
            return ("Deezer", "dot.radiowaves.left.and.right", Color(red: 0.95, green: 0.75, blue: 0.35))
        default:
            return ("Vista básica", "dot.radiowaves.left.and.right", Color(red: 0.95, green: 0.75, blue: 0.35))
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            hero
            reference
        }
        .sheet(item: $player) { target in
            PlayerSheet(target: target)
        }
        .task {
            #if DEBUG
            if player == nil,
               ProcessInfo.processInfo.arguments.contains("-autoPlayer"),
               let target = PlayerLinks.player(for: data) {
                player = target
            }
            #endif
        }
    }

    private var hero: some View {
        VStack(alignment: .leading, spacing: 14) {
            PillFlow(spacing: 6) {
                Pill(Format.kind(item.kind), systemImage: isYouTube ? "play.rectangle.fill" : "opticaldisc", tint: Theme.accent)
                if !item.releaseYear.isEmpty { Pill(item.releaseYear) }
                if !item.tracks.isEmpty { Pill("\(item.tracks.count) canciones", systemImage: "music.note.list") }
                if totalMs > 0 { Pill(Format.duration(ms: totalMs), systemImage: "clock") }
                Pill(sourcePill.0, systemImage: sourcePill.1, tint: sourcePill.2)
            }

            HStack(alignment: .top, spacing: 14) {
                cover

                VStack(alignment: .leading, spacing: 6) {
                    Text(item.name)
                        .font(.system(size: 24, weight: .bold, design: .rounded))
                        .foregroundStyle(Theme.textPrimary)
                        .lineLimit(3)
                        .minimumScaleFactor(0.8)

                    Text(artistLine)
                        .font(.system(size: 13))
                        .foregroundStyle(Theme.textSecondary)
                        .lineLimit(2)

                    if !item.label.isEmpty {
                        Text(item.label)
                            .font(.system(size: 11))
                            .foregroundStyle(Theme.textTertiary)
                            .lineLimit(1)
                    }
                }
                Spacer(minLength: 0)
            }

            if let target = PlayerLinks.player(for: data) {
                Button {
                    if isYouTube {
                        player = target
                    } else {
                        openSource()
                    }
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: isYouTube ? "play.rectangle.fill" : "arrow.up.forward.app")
                        Text(primaryTitle)
                    }
                }
                .buttonStyle(ActionButtonStyle(filled: true))
            }

            LazyVGrid(columns: secondaryColumns, spacing: 8) {
                if !isYouTube, let target = PlayerLinks.player(for: data) {
                    Button {
                        player = target
                    } label: {
                        secondaryLabel("Vista previa", systemImage: "play.circle")
                    }
                    .buttonStyle(ActionButtonStyle())
                }

                if canShuffle {
                    Button {
                        shuffle()
                    } label: {
                        secondaryLabel("Aleatorio", systemImage: "shuffle")
                    }
                    .buttonStyle(ActionButtonStyle())
                }

                Button {
                    UIPasteboard.general.string = item.spotifyUrl
                    withAnimation(.easeOut(duration: 0.2)) { copied = true }
                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.6) {
                        withAnimation(.easeOut(duration: 0.2)) { copied = false }
                    }
                } label: {
                    secondaryLabel(copied ? "Copiado" : "Copiar", systemImage: copied ? "checkmark" : "doc.on.doc")
                }
                .buttonStyle(ActionButtonStyle())

                if isYouTube {
                    Button {
                        openSource()
                    } label: {
                        secondaryLabel("YouTube", systemImage: "arrow.up.right")
                    }
                    .buttonStyle(ActionButtonStyle())
                }

                if let csvURL {
                    ShareLink(item: csvURL) {
                        secondaryLabel("CSV", systemImage: "square.and.arrow.up")
                    }
                    .buttonStyle(ActionButtonStyle())
                }
            }
        }
        .glassCard(padding: 16)
    }

    private var cover: some View {
        Group {
            if let url = URL(string: item.coverUrl), !item.coverUrl.isEmpty {
                AsyncImage(url: url) { image in
                    image.resizable().scaledToFill()
                } placeholder: {
                    coverPlaceholder
                }
            } else {
                coverPlaceholder
            }
        }
        .frame(width: 112, height: 112)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(Color.white.opacity(0.08), lineWidth: 1)
        )
    }

    private var secondaryColumns: [GridItem] {
        Array(repeating: GridItem(.flexible(), spacing: 8), count: isYouTube ? 3 : 2)
    }

    private func secondaryLabel(_ title: String, systemImage: String) -> some View {
        Label(title, systemImage: systemImage)
            .font(.system(size: 13, weight: .semibold))
            .lineLimit(1)
            .minimumScaleFactor(0.8)
            .frame(maxWidth: .infinity)
    }

    private var reference: some View {
        HStack(spacing: 10) {
            Image(systemName: "info.circle")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(Theme.accent)
            Text(isYouTube
                 ? "El video se reproduce con el reproductor oficial de YouTube. MusicLink no descarga audio."
                 : "El reproductor incrustado de Spotify solo suena muestras de 30 s en iPhone, incluso con sesión iniciada. «Escuchar completo» abre la app oficial de Spotify, la única que reproduce la canción entera. MusicLink no extrae audio.")
                .font(.system(size: 11))
                .foregroundStyle(Theme.textTertiary)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 4)
    }

    private var coverPlaceholder: some View {
        ZStack {
            LinearGradient(colors: [Theme.accent.opacity(0.25), Theme.accentDeep.opacity(0.15)], startPoint: .topLeading, endPoint: .bottomTrailing)
            Image(systemName: "music.note")
                .font(.system(size: 30, weight: .semibold))
                .foregroundStyle(Theme.accent.opacity(0.7))
        }
    }

    private var artistLine: String {
        if !item.artists.isEmpty {
            let artists = item.artists.joined(separator: " · ")
            if let album = item.albumName, !album.isEmpty {
                return "\(artists) · \(album)"
            }
            return artists
        }
        if !item.owner.isEmpty { return "Playlist de \(item.owner)" }
        return isYouTube ? "Canal desconocido" : "Artista desconocido"
    }

    private func shuffle() {
        let candidates = item.tracks.filter { !$0.id.isEmpty }
        guard let pick = candidates.randomElement(),
              let target = PlayerLinks.player(for: data, track: pick)
        else { return }
        player = target
    }

    private func openSource() {
        if let url = PlayerLinks.appURL(item: item, isYouTube: isYouTube) {
            if isYouTube || url.scheme != "spotify" {
                Opener.open(url)
            } else {
                Opener.openSpotifyOrWeb(url)
            }
        }
    }
}