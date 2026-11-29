import SwiftUI

enum LinkSource: String, CaseIterable, Identifiable {
    case spotify = "Spotify"
    case youtube = "YouTube"

    var id: String { rawValue }
    var icon: String { self == .spotify ? "music.note" : "play.rectangle.fill" }
    var placeholder: String {
        self == .spotify
            ? "https://open.spotify.com/album/…"
            : "https://youtube.com/watch?v=…"
    }
}

struct ContentView: View {
    @State private var input = ""
    @State private var busy = false
    @State private var errorMessage: String?
    @State private var result: Resolved?
    @State private var history: [HistoryEntry] = []
    @State private var source: LinkSource = .spotify
    @FocusState private var inputFocused: Bool

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    header
                    searchSection
                    if let result {
                        ResultView(data: result)
                            .id("result")
                    } else {
                        steps
                    }
                    if !history.isEmpty {
                        historySection
                    }
                    footer
                }
                .padding(.horizontal, 18)
                .padding(.top, 12)
                .padding(.bottom, 32)
            }
            .scrollDismissesKeyboard(.interactively)
            .background(Theme.background.ignoresSafeArea())
            .onChange(of: result?.item.id) { _, newValue in
                guard newValue != nil else { return }
                withAnimation(.easeInOut(duration: 0.35)) {
                    proxy.scrollTo("result", anchor: .top)
                }
            }
        }
        .onAppear {
            history = HistoryStore.load()
            #if DEBUG
            let arguments = ProcessInfo.processInfo.arguments
            if let index = arguments.firstIndex(of: "-resolvedURL"), arguments.count > index + 1 {
                analyze(arguments[index + 1])
            }
            #endif
        }
        .onOpenURL(perform: handleDeepLink)
        .tint(Theme.accent)
    }

    private var header: some View {
        HStack(spacing: 10) {
            ZStack {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(LinearGradient(colors: [Theme.accent, Theme.accentDeep], startPoint: .topLeading, endPoint: .bottomTrailing))
                    .frame(width: 34, height: 34)
                Image(systemName: "waveform")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(Color(red: 0.02, green: 0.09, blue: 0.06))
            }
            VStack(alignment: .leading, spacing: 0) {
                Text("MusicLink").font(.system(size: 17, weight: .semibold))
                Text("Ficha y reproductor oficial").font(.system(size: 11)).foregroundStyle(Theme.textTertiary)
            }
            Spacer()
            Pill("Nativa", systemImage: "iphone", tint: Theme.accent)
        }
        .padding(.top, 4)
    }

    private var searchSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Tu enlace de Spotify,\nlisto para escuchar.")
                .font(.system(size: 30, weight: .bold, design: .rounded))
                .foregroundStyle(Theme.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
            Text("Pega un álbum, playlist o canción. MusicLink muestra la ficha, deja oír una vista previa y abre la app oficial de Spotify, la única que reproduce la canción completa.")
                .font(.system(size: 14))
                .foregroundStyle(Theme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)

            sourcePicker

            VStack(spacing: 10) {
                HStack(spacing: 8) {
                    Image(systemName: "link")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(Theme.textTertiary)
                    TextField("", text: $input, prompt: Text(source.placeholder).foregroundStyle(Theme.textTertiary))
                        .font(.system(size: 15))
                        .foregroundStyle(Theme.textPrimary)
                        .keyboardType(.URL)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .submitLabel(.go)
                        .focused($inputFocused)
                        .onSubmit { analyze() }
                    pasteButton
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 13)
                .background(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .fill(Color.white.opacity(0.05))
                        .overlay(
                            RoundedRectangle(cornerRadius: 18, style: .continuous)
                                .stroke(inputFocused ? Theme.accent.opacity(0.5) : Theme.stroke, lineWidth: 1)
                        )
                )

                Button {
                    analyze()
                } label: {
                    HStack(spacing: 8) {
                        if busy {
                            ProgressView().tint(Color(red: 0.02, green: 0.09, blue: 0.06))
                        } else {
                            Image(systemName: "magnifyingglass")
                        }
                        Text(busy ? "Analizando…" : "Analizar enlace")
                    }
                }
                .buttonStyle(ActionButtonStyle(filled: true))
                .disabled(busy)

                if let errorMessage {
                    Text(errorMessage)
                        .font(.system(size: 12))
                        .foregroundStyle(Color(red: 0.98, green: 0.55, blue: 0.5))
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
        }
    }

    private var sourcePicker: some View {
        HStack(spacing: 8) {
            ForEach(LinkSource.allCases) { option in
                Button {
                    source = option
                    errorMessage = nil
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: option.icon).font(.system(size: 12, weight: .semibold))
                        Text(option.rawValue).font(.system(size: 13, weight: .semibold))
                    }
                    .foregroundStyle(source == option ? Color(red: 0.02, green: 0.09, blue: 0.06) : Theme.textSecondary)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .background(
                        Capsule().fill(source == option ? Theme.accent.opacity(0.85) : Color.white.opacity(0.05))
                    )
                    .overlay(Capsule().stroke(source == option ? .clear : Theme.stroke, lineWidth: 1))
                }
                .buttonStyle(.plain)
            }
            Spacer()
        }
    }

    private var pasteButton: some View {
        Button {
            if let clipboard = UIPasteboard.general.string, !clipboard.isEmpty {
                input = clipboard.trimmingCharacters(in: .whitespacesAndNewlines)
                analyze(input)
            }
        } label: {
            Image(systemName: "doc.on.clipboard")
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(Theme.accent)
                .padding(6)
                .background(Circle().fill(Theme.accent.opacity(0.12)))
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Pegar enlace")
    }

    private var steps: some View {
        VStack(spacing: 10) {
            stepRow(icon: "link", title: "1 · Pega el enlace", text: "Compártelo desde Spotify: Compartir → Copiar enlace.")
            stepRow(icon: "list.bullet.rectangle", title: "2 · Revisa la ficha", text: "Portada, artistas, año y canciones, sin salir de la app.")
            stepRow(icon: "play.circle", title: "3 · Escúchalo completo", text: "«Escuchar completo» abre la app oficial de Spotify. La vista previa dentro de MusicLink dura 30 s.")
        }
    }

    private func stepRow(icon: String, title: String, text: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(Theme.accent)
                .frame(width: 22)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.system(size: 14, weight: .semibold)).foregroundStyle(Theme.textPrimary)
                Text(text).font(.system(size: 13)).foregroundStyle(Theme.textTertiary)
            }
            Spacer(minLength: 0)
        }
        .glassCard(padding: 14)
    }

    private var historySection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Consultas recientes")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Theme.textSecondary)
                Spacer()
                Button("Borrar") {
                    HistoryStore.clear()
                    history = []
                }
                .font(.system(size: 12))
                .foregroundStyle(Theme.textTertiary)
            }
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(history) { entry in
                        Button {
                            analyze(entry.url)
                        } label: {
                            HStack(spacing: 10) {
                                AsyncImage(url: URL(string: entry.coverUrl)) { image in
                                    image.resizable().scaledToFill()
                                } placeholder: {
                                    Color.white.opacity(0.06)
                                }
                                .frame(width: 42, height: 42)
                                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(entry.name)
                                        .font(.system(size: 13, weight: .semibold))
                                        .foregroundStyle(Theme.textPrimary)
                                        .lineLimit(1)
                                    Text(Format.kind(entry.kind))
                                        .font(.system(size: 11))
                                        .foregroundStyle(Theme.textTertiary)
                                }
                                .frame(width: 130, alignment: .leading)
                            }
                            .padding(8)
                            .background(
                                RoundedRectangle(cornerRadius: 16, style: .continuous)
                                    .fill(Color.white.opacity(0.04))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                                            .stroke(Theme.stroke, lineWidth: 1)
                                    )
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    private var footer: some View {
        Text("MusicLink muestra metadatos públicos y el reproductor oficial de Spotify o YouTube. No descarga, extrae ni convierte audio protegido.")
            .font(.system(size: 11))
            .foregroundStyle(Theme.textTertiary)
            .padding(.top, 6)
    }

    private func analyze(_ raw: String? = nil) {
        guard !busy else { return }
        let value = (raw ?? input).trimmingCharacters(in: .whitespacesAndNewlines)
        guard !value.isEmpty else {
            errorMessage = ResolveError.empty.errorDescription
            return
        }
        input = value
        inputFocused = false
        busy = true
        errorMessage = nil

        Task {
            do {
                let data = try await MusicLinkService.shared.resolve(value)
                result = data
                history = HistoryStore.push(
                    HistoryEntry(
                        url: value,
                        kind: data.item.kind,
                        name: data.item.name,
                        artists: data.item.artists,
                        coverUrl: data.item.coverUrl,
                        source: data.source,
                        at: Date()
                    ),
                    into: history
                )
            } catch {
                errorMessage = error.localizedDescription
            }
            busy = false
        }
    }

    private func handleDeepLink(_ url: URL) {
        guard url.scheme == "musiclink",
              let components = URLComponents(url: url, resolvingAgainstBaseURL: false),
              let link = components.queryItems?.first(where: { $0.name == "url" })?.value
        else { return }
        if link.contains("youtu") {
            source = .youtube
        } else {
            source = .spotify
        }
        analyze(link)
    }
}