struct NativeChangeBridge: Equatable, Sendable {
    static let limit = 6
    static let flat = 0.45

    let levels: [Double]

    init(first: Double, changes: [Double], last: Double) {
        let leading = changes.count > Self.limit ? Array(changes.prefix(Self.limit - 1)) : changes
        var running = [first]
        for change in leading { running.append((running.last ?? first) + change) }
        if leading.count < changes.count { running.append(last) }
        let low = running.min() ?? 0
        let span = (running.max() ?? 0) - low
        levels = running.map { span > 0 ? ($0 - low) / span : 0.5 }
    }

    var count: Int { levels.count - 1 }

    static func closing(_ changes: [Double], first: Double, last: Double) -> [Double] {
        let gap = changes.reduce(last - first, -)
        return abs(gap) > 1e-6 * max(abs(first), abs(last), 1) ? changes + [gap] : changes
    }

    static func folds(_ changes: Int) -> Bool { changes > limit }

    static func frame(from old: Self, to new: Self, time: Double) -> (levels: [Double], bead: Double, isNew: Bool) {
        let start = new.levels[0]
        guard time >= flat else {
            let share = max(0, time / flat)
            return (old.levels.map { $0 + (start - $0) * share }, 1 - share, false)
        }
        let walk = min(1, (time - flat) / (1 - flat)) * Double(new.count)
        let levels = new.levels.indices.map { index in
            let whole = min(index, Int(walk))
            let part = index > whole ? walk - Double(whole) : 0
            guard part > 0, whole < new.count else { return new.levels[whole] }
            return new.levels[whole] + (new.levels[whole + 1] - new.levels[whole]) * part
        }
        return (levels, new.levels.count > 1 ? walk / Double(new.count) : 1, true)
    }
}
