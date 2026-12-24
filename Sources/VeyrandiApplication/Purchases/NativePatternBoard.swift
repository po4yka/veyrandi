public enum NativePatternDimension: CaseIterable, Hashable, Sendable {
    case category
    case payee
    case weekday
    case timeOfDay
    case income

    public init(_ key: NativePatternKey) {
        self =
            switch key {
            case .category: .category
            case .payee: .payee
            case .weekday: .weekday
            case .timeBand, .noTime: .timeOfDay
            case .afterIncome, .noIncome: .income
            }
    }

    public var isRanked: Bool { self == .category || self == .payee }
}

public struct NativePatternBoard: Equatable, Sendable {
    public struct Row: Identifiable, Equatable, Sendable {
        public let id: Int
        public let group: NativePatternGroup?
    }

    public private(set) var dimension: NativePatternDimension
    private var order: [NativePatternKey] = []

    public init(_ groups: [NativePatternGroup]) {
        dimension = Self.leading(groups).map { NativePatternDimension($0.key) } ?? .category
        turn(to: dimension, in: groups)
    }

    public mutating func turn(to dimension: NativePatternDimension, in groups: [NativePatternGroup]) {
        self.dimension = dimension
        let own = groups.filter { NativePatternDimension($0.key) == dimension }
        let ranked = own.sorted { Self.rank($0) > Self.rank($1) }
        order = (dimension.isRanked ? ranked : own).map(\.key)
    }

    public func rows(_ groups: [NativePatternGroup]) -> [Row] {
        let own = groups.filter { NativePatternDimension($0.key) == dimension }
        guard !own.isEmpty else { return [Row(id: 0, group: nil)] }
        let keys = order + own.map(\.key).filter { !order.contains($0) }
        let rows = own.compactMap { group in keys.firstIndex(of: group.key).map { Row(id: $0, group: group) } }
        return dimension.isRanked ? rows.sorted { $0.id < $1.id } : rows
    }

    public func leading(_ groups: [NativePatternGroup]) -> NativePatternGroup? {
        Self.leading(groups.filter { NativePatternDimension($0.key) == dimension })
    }

    private static func leading(_ groups: [NativePatternGroup]) -> NativePatternGroup? {
        groups.filter { ($0.percent ?? 0) > 0 }.max { rank($0) < rank($1) }
    }

    private static func rank(_ group: NativePatternGroup) -> (Int, Int) { (group.percent ?? -1, group.answered) }
}
