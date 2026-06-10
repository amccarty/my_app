import SwiftUI

// MARK: - Menu Bar Content

/// The content of the MenuBarExtra dropdown menu.
/// Each direct child View becomes one native NSMenu item.
struct MenuBarView: View {
    @EnvironmentObject private var appState: AppState
    @Environment(\.openSettings) private var openSettings

    var body: some View {
        // ── Status ───────────────────────────────────────────────
        Label {
            Text(appState.serverStatus.displayText)
        } icon: {
            Image(systemName: "circle.fill")
                .foregroundStyle(statusColor)
        }

        Text(appState.baseURL)
            .foregroundStyle(.secondary)

        Divider()

        // ── Loaded models ─────────────────────────────────────────
        if appState.serverStatus.isOnline {
            if appState.loadedModels.isEmpty {
                Label("No model loaded", systemImage: "cpu")
                    .foregroundStyle(.secondary)
            } else {
                ForEach(appState.loadedModels) { model in
                    modelLabel(for: model)
                    modelDetailText(for: model)
                }
            }

            let extra = appState.allModels.count - appState.loadedModels.count
            if extra > 0 {
                Text("\(extra) other model\(extra == 1 ? "" : "s") available")
                    .foregroundStyle(.secondary)
            }
        } else {
            Label("–", systemImage: "minus.circle")
                .foregroundStyle(.secondary)
        }

        Divider()

        // ── System resources ──────────────────────────────────────
        if let cpu = appState.cpuUsage {
            Label {
                Text("CPU  \(Int(cpu.rounded()))%")
            } icon: {
                Image(systemName: "cpu")
                    .foregroundStyle(resourceColor(cpu))
            }
        }

        if let gpu = appState.gpuUsage {
            Label {
                Text("GPU  \(Int(gpu.rounded()))%")
            } icon: {
                Image(systemName: "memorychip")
                    .foregroundStyle(resourceColor(gpu))
            }
        }

        if let updated = appState.lastUpdated {
            Text("Updated \(updated, style: .relative) ago")
                .foregroundStyle(.secondary)
        }

        Divider()

        // ── Actions ───────────────────────────────────────────────
        Button(appState.isRefreshing ? "Refreshing…" : "Refresh") {
            appState.refresh()
        }
        .disabled(appState.isRefreshing)

        Button("Settings…") {
            openSettings()
            NSApp.activate(ignoringOtherApps: true)
        }

        Divider()

        Button("Quit LM Studio Monitor") {
            NSApplication.shared.terminate(nil)
        }
    }

    // MARK: Model helpers

    @ViewBuilder
    private func modelLabel(for model: ModelInfo) -> some View {
        Label {
            Text(model.id)
                .lineLimit(1)
                .truncationMode(.middle)
        } icon: {
            Image(systemName: "cpu.fill")
                .foregroundStyle(.blue)
        }
    }

    @ViewBuilder
    private func modelDetailText(for model: ModelInfo) -> some View {
        let parts: [String] = [
            model.quantization,
            model.backendDisplayName != "?" ? model.backendDisplayName : nil,
            model.contextLengthFormatted
        ].compactMap { $0 }

        if !parts.isEmpty {
            Text(parts.joined(separator: " · "))
                .foregroundStyle(.secondary)
        }
    }

    // MARK: Colors

    private var statusColor: Color {
        switch appState.serverStatus {
        case .online:               return .green
        case .offline:              return .red
        case .connecting:           return .yellow
        case .unknown:              return .gray
        }
    }

    private func resourceColor(_ percent: Double) -> Color {
        switch percent {
        case 80...:  return .red
        case 50...:  return .orange
        default:     return .green
        }
    }
}

// MARK: - Menu Bar Icon Label

/// The compact label shown in the menu bar itself.
struct MenuBarIconView: View {
    @ObservedObject var appState: AppState

    var body: some View {
        HStack(spacing: 3) {
            Image(systemName: "brain.head.profile")
            Circle()
                .fill(dotColor)
                .frame(width: 6, height: 6)
        }
        .help(appState.serverStatus.displayText)
    }

    private var dotColor: Color {
        switch appState.serverStatus {
        case .online:     return .green
        case .offline:    return .red
        case .connecting: return .yellow
        case .unknown:    return .gray
        }
    }
}
