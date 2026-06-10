import Foundation

// MARK: - Configuration

struct LMStudioConfig {
    var scheme: String = "http"
    var host: String   = "localhost"
    var port: Int      = 1234
    var apiKey: String = ""

    var baseURL: String { "\(scheme)://\(host):\(port)" }
}

// MARK: - Client

actor LMStudioClient {
    private var config: LMStudioConfig
    private let session: URLSession

    init(config: LMStudioConfig = LMStudioConfig()) {
        self.config = config
        let cfg = URLSessionConfiguration.default
        cfg.timeoutIntervalForRequest  = 5.0
        cfg.timeoutIntervalForResource = 10.0
        self.session = URLSession(configuration: cfg)
    }

    func updateConfig(_ newConfig: LMStudioConfig) {
        self.config = newConfig
    }

    // MARK: - Endpoints

    /// Fetch all available/loaded models via the LM Studio v0 REST API.
    func fetchModels() async throws -> ModelsResponse {
        let url = try requireURL(path: "/api/v0/models")
        let (data, response) = try await session.data(for: authorisedRequest(url))
        try validate(response)
        return try decode(ModelsResponse.self, from: data)
    }

    /// Lightweight liveness check using the OpenAI-compatible endpoint.
    @discardableResult
    func checkHealth() async throws -> Bool {
        let url = try requireURL(path: "/v1/models")
        let (_, response) = try await session.data(for: authorisedRequest(url))
        try validate(response)
        return true
    }

    // MARK: - Helpers

    private func requireURL(path: String) throws -> URL {
        var components        = URLComponents()
        components.scheme     = config.scheme
        components.host       = config.host
        components.port       = config.port
        components.path       = path
        guard let url = components.url else { throw LMStudioError.invalidURL }
        return url
    }

    private func authorisedRequest(_ url: URL) -> URLRequest {
        var req = URLRequest(url: url)
        if !config.apiKey.isEmpty {
            req.setValue("Bearer \(config.apiKey)", forHTTPHeaderField: "Authorization")
        }
        return req
    }

    private func validate(_ response: URLResponse) throws {
        guard let http = response as? HTTPURLResponse else {
            throw LMStudioError.invalidResponse
        }
        guard (200..<300).contains(http.statusCode) else {
            throw LMStudioError.httpError(http.statusCode)
        }
    }

    private func decode<T: Decodable>(_ type: T.Type, from data: Data) throws -> T {
        do {
            return try JSONDecoder().decode(type, from: data)
        } catch {
            throw LMStudioError.decodingError(error.localizedDescription)
        }
    }
}

// MARK: - Errors

enum LMStudioError: LocalizedError {
    case invalidURL
    case invalidResponse
    case httpError(Int)
    case decodingError(String)

    var errorDescription: String? {
        switch self {
        case .invalidURL:               return "Invalid server URL"
        case .invalidResponse:          return "Invalid response from server"
        case .httpError(let code):      return "HTTP error \(code)"
        case .decodingError(let msg):   return "Failed to decode response: \(msg)"
        }
    }
}
