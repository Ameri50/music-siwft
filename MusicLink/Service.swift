import Foundation

enum ResolveError: LocalizedError {
    case empty
    case server(String)
    case transport(String)
    case decoding

    var errorDescription: String? {
        switch self {
        case .empty:
            return "Pega primero un enlace de Spotify o YouTube."
        case .server(let message):
            return message
        case .transport(let message):
            return "No se pudo conectar: \(message)"
        case .decoding:
            return "La respuesta del servidor no se pudo leer."
        }
    }
}

struct MusicLinkService {
    static let shared = MusicLinkService()

    private let endpoint = URL(string: "https://descargar-music.vercel.app/api/resolve")!

    func resolve(_ rawLink: String) async throws -> Resolved {
        let link = rawLink.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !link.isEmpty else { throw ResolveError.empty }

        var components = URLComponents(url: endpoint, resolvingAgainstBaseURL: false)!
        components.queryItems = [URLQueryItem(name: "url", value: link)]
        var request = URLRequest(url: components.url!)
        request.timeoutInterval = 30
        request.setValue("application/json", forHTTPHeaderField: "Accept")

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await URLSession.shared.data(for: request)
        } catch {
            throw ResolveError.transport(error.localizedDescription)
        }

        guard let http = response as? HTTPURLResponse else { throw ResolveError.decoding }
        guard (200..<300).contains(http.statusCode) else {
            let message = (try? JSONDecoder().decode(ErrorBody.self, from: data))?.error
            throw ResolveError.server(message ?? "El servidor respondió \(http.statusCode).")
        }

        do {
            return try JSONDecoder().decode(Resolved.self, from: data)
        } catch {
            throw ResolveError.decoding
        }
    }

    private struct ErrorBody: Decodable {
        let error: String?
    }
}