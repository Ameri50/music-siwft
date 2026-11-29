import SwiftUI

struct PlayerSheet: View {
    @Environment(\.dismiss) private var dismiss

    let target: PlayerTarget

    @State private var spotifyURL: URL
    @State private var inLogin: Bool

    init(target: PlayerTarget) {
        self.target = target
        #if DEBUG
        let startInLogin = ProcessInfo.processInfo.arguments.contains("-autoLogin")
        #else
        let startInLogin = false
        #endif

        var initial = URL(string: "about:blank")!
        if case .spotify(let embed) = target.content {
            initial = startInLogin
                ? PlayerLinks.loginURL(continuingTo: embed)
                : embed
        }
        _spotifyURL = State(initialValue: initial)
        _inLogin = State(initialValue: startInLogin)
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                hintBar
                player
            }
            .background(Color.black)
            .navigationTitle(target.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 13, weight: .bold))
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        openApp()
                    } label: {
                        Image(systemName: "arrow.up.forward.app")
                            .font(.system(size: 15, weight: .semibold))
                    }
                    .accessibilityLabel(target.isYouTube ? "Abrir en YouTube" : "Abrir en Spotify")
                }
            }
        }
        .preferredColorScheme(.dark)
    }

    @ViewBuilder
    private var player: some View {
        switch target.content {
        case .youtube(let id):
            WebView(content: .youtube(id: id))
                .background(Color.black)
        case .spotify:
            WebView(content: .url(spotifyURL))
                .background(Color.black)
        }
    }

    private var hintBar: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: target.isYouTube ? "play.rectangle.fill" : "info.circle")
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(target.isYouTube ? Theme.youtube : Theme.accent)
                .padding(.top, 1)

            VStack(alignment: .leading, spacing: 6) {
                Text(target.isYouTube
                     ? "Reproductor oficial de YouTube. El audio lo sirve YouTube."
                     : (inLogin
                        ? "Entra con tu correo o con Google. La sesión no desbloquea el audio completo aquí: Spotify solo permite muestras en reproductores incrustados."
                        : "Vista previa de 30 s: Spotify solo reproduce muestras en reproductores incrustados, incluso con sesión iniciada. La canción completa suena en la app oficial."))
                    .font(.system(size: 11))
                    .foregroundStyle(Theme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)

                if !target.isYouTube {
                    HStack(spacing: 10) {
                        Button {
                            openApp()
                        } label: {
                            Text("Abrir en la app de Spotify")
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(Theme.accent)
                        }

                        Text("·").foregroundStyle(Theme.textTertiary)

                        if inLogin {
                            Button {
                                if case .spotify(let embed) = target.content {
                                    spotifyURL = embed
                                }
                                inLogin = false
                            } label: {
                                Text("Volver al reproductor")
                                    .font(.system(size: 11, weight: .semibold))
                                    .foregroundStyle(Theme.accent)
                            }
                        } else {
                            Button {
                                if case .spotify(let embed) = target.content {
                                    spotifyURL = PlayerLinks.loginURL(continuingTo: embed)
                                }
                                inLogin = true
                            } label: {
                                Text("Iniciar sesión (opcional)")
                                    .font(.system(size: 11, weight: .semibold))
                                    .foregroundStyle(Theme.textTertiary)
                            }
                        }
                    }
                }
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(Theme.accent.opacity(0.06))
        .overlay(alignment: .bottom) {
            Rectangle().fill(Theme.stroke).frame(height: 1)
        }
    }

    private func openApp() {
        guard let appURL = target.appURL else { return }
        if target.isYouTube || appURL.scheme != "spotify" {
            Opener.open(appURL)
        } else {
            Opener.openSpotifyOrWeb(appURL)
        }
    }
}