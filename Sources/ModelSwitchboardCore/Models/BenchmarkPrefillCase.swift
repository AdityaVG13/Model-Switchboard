import Foundation

/// One response-time measurement in the context suite.
public struct BenchmarkPrefillCase: Codable, Equatable, Sendable {
    public let label: String
    public let promptEstTokens: Int?
    public let ttftMS: Double?
    public let totalMS: Double?
    public let decodeTokensPerSec: Double?

    public init(
        label: String,
        promptEstTokens: Int?,
        ttftMS: Double?,
        decodeTokensPerSec: Double?,
        totalMS: Double? = nil
    ) {
        self.label = label
        self.promptEstTokens = promptEstTokens
        self.ttftMS = ttftMS
        self.totalMS = totalMS
        self.decodeTokensPerSec = decodeTokensPerSec
    }

    enum CodingKeys: String, CodingKey {
        case label
        case promptEstTokens = "prompt_est_tokens"
        case ttftMS = "ttft_ms"
        case totalMS = "total_ms"
        case decodeTokensPerSec = "decode_tokens_per_sec"
    }
}
