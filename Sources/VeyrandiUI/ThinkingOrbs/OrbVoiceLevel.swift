public import Foundation

/// The level input of the listening orb. It rises to 1 when a word arrives and falls back to rest when no word
/// arrives. Audio never reaches it; only the time of the last word does.
public struct OrbVoiceLevel: Equatable, Sendable {
    /// The seconds from a word to rest.
    public static let decay: TimeInterval = 0.6
    private var heardAt: Date?

    public init() {}

    public mutating func heard(at instant: Date) { heardAt = instant }

    public func level(at instant: Date) -> Double {
        guard let heardAt else { return 0 }
        return min(1, max(0, 1 - instant.timeIntervalSince(heardAt) / Self.decay))
    }

    public static func wordCount(_ text: String) -> Int { text.split(whereSeparator: \.isWhitespace).count }
}
