public import Foundation

public struct OrbVoiceLevel: Equatable, Sendable {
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
