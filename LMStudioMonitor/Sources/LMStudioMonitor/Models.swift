import Foundation

// MARK: - LM Studio API Response Models

struct ModelsResponse: Decodable {
    let object: String
    let data: [ModelInfo]
}

struct ModelInfo: Decodable, Identifiable {
    let id: String
    let object: String
    let type: ModelType
    let publisher: String?
    let arch: String?
    let compatibilityType: CompatibilityType?
    let quantization: String?
    let state: ModelState
    let maxContextLength: Int?

    enum CodingKeys: String, CodingKey {
        case id, object, type, publisher, arch
        case compatibilityType = "compatibility_type"
        case quantization, state
        case maxContextLength = "max_context_length"
    }

    var isLoaded: Bool { state == .loaded }

    var backendDisplayName: String {
        switch compatibilityType {
        case .mlx:  return "MLX"
        case .gguf: return "llama.cpp"
        case .none, .unknown: return compatibilityType?.rawValue ?? "?"
        }
    }

    var contextLengthFormatted: String? {
        guard let ctx = maxContextLength else { return nil }
        if ctx >= 1_000 { return "\(ctx / 1_000)K ctx" }
        return "\(ctx) ctx"
    }
}

enum ModelType: String, Decodable {
    case llm
    case vlm
    case embeddings
    case unknown

    init(from decoder: Decoder) throws {
        let value = try decoder.singleValueContainer().decode(String.self)
        self = ModelType(rawValue: value) ?? .unknown
    }
}

enum ModelState: String, Decodable {
    case loaded
    case notLoaded = "not-loaded"
    case loading
    case unknown

    init(from decoder: Decoder) throws {
        let value = try decoder.singleValueContainer().decode(String.self)
        self = ModelState(rawValue: value) ?? .unknown
    }
}

enum CompatibilityType: String, Decodable {
    case gguf
    case mlx
    case unknown

    init(from decoder: Decoder) throws {
        let value = try decoder.singleValueContainer().decode(String.self)
        self = CompatibilityType(rawValue: value) ?? .unknown
    }
}

// MARK: - Server Status

enum ServerStatus: Equatable {
    case unknown
    case connecting
    case online
    case offline(String)

    var isOnline: Bool {
        if case .online = self { return true }
        return false
    }

    var displayText: String {
        switch self {
        case .unknown:          return "Unknown"
        case .connecting:       return "Connecting…"
        case .online:           return "Online"
        case .offline(let msg): return msg.isEmpty ? "Offline" : "Offline — \(msg)"
        }
    }

    static func == (lhs: ServerStatus, rhs: ServerStatus) -> Bool {
        switch (lhs, rhs) {
        case (.unknown, .unknown),
             (.connecting, .connecting),
             (.online, .online):
            return true
        case (.offline(let a), .offline(let b)):
            return a == b
        default:
            return false
        }
    }
}
