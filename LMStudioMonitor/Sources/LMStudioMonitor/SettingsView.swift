import SwiftUI

// MARK: - Settings Window

struct SettingsView: View {
    @EnvironmentObject private var appState: AppState

    // Local copies so the user can edit without immediately applying
    @State private var host:         String = ""
    @State private var portString:   String = ""
    @State private var apiKey:       String = ""
    @State private var useHTTPS:     Bool   = false
    @State private var pollInterval: Double = 5.0

    @State private var showSavedBanner = false

    var body: some View {
        Form {
            // ── Connection ─────────────────────────────────────────
            Section("Connection") {
                LabeledContent("Host") {
                    TextField("localhost or IP", text: $host)
                        .textFieldStyle(.roundedBorder)
                        .frame(maxWidth: 220)
                }

                LabeledContent("Port") {
                    TextField("1234", text: $portString)
                        .textFieldStyle(.roundedBorder)
                        .frame(maxWidth: 80)
                        #if os(macOS)
                        .onSubmit { sanitisePort() }
                        #endif
                }

                Toggle("Use HTTPS", isOn: $useHTTPS)

                LabeledContent("Preview") {
                    Text(previewURL)
                        .foregroundStyle(.secondary)
                        .textSelection(.enabled)
                }
            }

            // ── Authentication ────────────────────────────────────
            Section("Authentication (optional)") {
                LabeledContent("API Key") {
                    SecureField("Bearer token", text: $apiKey)
                        .textFieldStyle(.roundedBorder)
                        .frame(maxWidth: 220)
                }
                Text("Leave blank if your LM Studio server has no authentication enabled.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            // ── Polling ───────────────────────────────────────────
            Section("Polling") {
                LabeledContent("Interval: \(Int(pollInterval))s") {
                    Slider(value: $pollInterval, in: 2...60, step: 1)
                        .frame(maxWidth: 200)
                }
                Text("How often the menu bar checks the LM Studio server.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            // ── Actions ───────────────────────────────────────────
            HStack {
                Spacer()

                if showSavedBanner {
                    Label("Saved", systemImage: "checkmark.circle.fill")
                        .foregroundStyle(.green)
                        .transition(.opacity)
                }

                Button("Cancel") { loadFromAppState() }
                    .keyboardShortcut(.cancelAction)

                Button("Save & Apply") { save() }
                    .keyboardShortcut(.defaultAction)
                    .buttonStyle(.borderedProminent)
            }
        }
        .formStyle(.grouped)
        .padding()
        .frame(minWidth: 420, minHeight: 380)
        .onAppear { loadFromAppState() }
    }

    // MARK: - Helpers

    private var previewURL: String {
        let scheme = useHTTPS ? "https" : "http"
        let p      = Int(portString) ?? 1234
        let h      = host.isEmpty ? "localhost" : host
        return "\(scheme)://\(h):\(p)"
    }

    private func loadFromAppState() {
        host         = appState.host
        portString   = String(appState.port)
        apiKey       = appState.apiKey
        useHTTPS     = appState.useHTTPS
        pollInterval = appState.pollInterval
    }

    private func sanitisePort() {
        if let v = Int(portString), (1...65535).contains(v) { return }
        portString = "1234"
    }

    private func save() {
        sanitisePort()
        appState.host         = host.trimmingCharacters(in: .whitespaces).isEmpty ? "localhost" : host.trimmingCharacters(in: .whitespaces)
        appState.port         = Int(portString) ?? 1234
        appState.apiKey       = apiKey.trimmingCharacters(in: .whitespaces)
        appState.useHTTPS     = useHTTPS
        appState.pollInterval = pollInterval
        appState.applySettings()

        withAnimation {
            showSavedBanner = true
        }
        Task {
            try? await Task.sleep(for: .seconds(2))
            withAnimation { showSavedBanner = false }
        }
    }
}

#Preview {
    SettingsView()
        .environmentObject(AppState())
}
