import SwiftUI
import Combine

// MARK: - Application State

@MainActor
final class AppState: ObservableObject {

    // MARK: Live data (published for UI updates)

    @Published private(set) var serverStatus: ServerStatus = .unknown
    @Published private(set) var loadedModels: [ModelInfo]  = []
    @Published private(set) var allModels: [ModelInfo]     = []
    @Published private(set) var lastUpdated: Date?         = nil
    @Published private(set) var lastError: String?         = nil
    @Published private(set) var cpuUsage: Double?          = nil
    @Published private(set) var gpuUsage: Double?          = nil
    @Published private(set) var isRefreshing: Bool         = false

    // MARK: Persisted settings

    @Published var host: String = UserDefaults.standard.string(forKey: Keys.host) ?? "localhost" {
        didSet { UserDefaults.standard.set(host, forKey: Keys.host) }
    }
    @Published var port: Int = {
        let stored = UserDefaults.standard.integer(forKey: Keys.port)
        return stored > 0 ? stored : 1234
    }() {
        didSet { UserDefaults.standard.set(port, forKey: Keys.port) }
    }
    @Published var apiKey: String = UserDefaults.standard.string(forKey: Keys.apiKey) ?? "" {
        didSet { UserDefaults.standard.set(apiKey, forKey: Keys.apiKey) }
    }
    @Published var useHTTPS: Bool = UserDefaults.standard.bool(forKey: Keys.useHTTPS) {
        didSet { UserDefaults.standard.set(useHTTPS, forKey: Keys.useHTTPS) }
    }
    @Published var pollInterval: Double = {
        let stored = UserDefaults.standard.double(forKey: Keys.pollInterval)
        return stored > 0 ? stored : 5.0
    }() {
        didSet { UserDefaults.standard.set(pollInterval, forKey: Keys.pollInterval) }
    }

    // MARK: Derived

    var baseURL: String {
        "\(useHTTPS ? "https" : "http")://\(host):\(port)"
    }

    // MARK: Private

    private var client        = LMStudioClient()
    private let systemMonitor = SystemMonitor()
    private var pollTask: Task<Void, Never>?

    // MARK: Lifecycle

    init() {
        Task {
            await client.updateConfig(makeConfig())
            startPolling()
        }
    }

    deinit {
        pollTask?.cancel()
    }

    // MARK: Public API

    func refresh() {
        Task { await poll() }
    }

    /// Call this after changing host/port/apiKey/useHTTPS in Settings.
    func applySettings() {
        Task { await client.updateConfig(makeConfig()) }
        startPolling()
    }

    func startPolling() {
        pollTask?.cancel()
        pollTask = Task { [weak self] in
            guard let self else { return }
            while !Task.isCancelled {
                await self.poll()
                try? await Task.sleep(for: .seconds(self.pollInterval))
            }
        }
    }

    func stopPolling() {
        pollTask?.cancel()
        pollTask = nil
    }

    // MARK: Private helpers

    private func makeConfig() -> LMStudioConfig {
        LMStudioConfig(
            scheme: useHTTPS ? "https" : "http",
            host:   host,
            port:   port,
            apiKey: apiKey
        )
    }

    private func poll() async {
        isRefreshing = true
        defer { isRefreshing = false }

        // Sample system resources on every poll
        cpuUsage = systemMonitor.cpuUsage()
        gpuUsage = systemMonitor.gpuUsage()

        // Transition to "connecting" only on first poll
        if case .unknown = serverStatus { serverStatus = .connecting }

        do {
            let response  = try await client.fetchModels()
            allModels     = response.data
            loadedModels  = response.data.filter(\.isLoaded)
            serverStatus  = .online
            lastUpdated   = Date()
            lastError     = nil
        } catch {
            serverStatus = .offline(shortErrorMessage(error))
            loadedModels = []
            lastError    = error.localizedDescription
        }
    }

    private func shortErrorMessage(_ error: Error) -> String {
        let desc = error.localizedDescription.lowercased()
        if desc.contains("refused")  { return "Connection refused" }
        if desc.contains("timed out") || desc.contains("timeout") { return "Timeout" }
        if desc.contains("hostname") || desc.contains("host")     { return "Host unreachable" }
        if desc.contains("network")                               { return "Network error" }
        return ""
    }

    // MARK: UserDefaults keys

    private enum Keys {
        static let host         = "lmstudio_host"
        static let port         = "lmstudio_port"
        static let apiKey       = "lmstudio_api_key"
        static let useHTTPS     = "lmstudio_use_https"
        static let pollInterval = "lmstudio_poll_interval"
    }
}
