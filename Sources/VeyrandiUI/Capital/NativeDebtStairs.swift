import VeyrandiApplication
import VeyrandiCore
import VeyrandiPresentation

struct NativeDebtStairs: Equatable, Sendable {
    struct Tread: Equatable, Sendable {
        let start: Double
        let level: Double
    }

    struct Corner: Equatable, Sendable {
        let place: Double
        let level: Double
    }

    let treads: [Tread]
    let today: Double
    let ends: Bool

    init(treads: [Tread], today: Double, ends: Bool) {
        self.treads = treads
        self.today = today
        self.ends = ends
    }

    init(_ course: NativeDebtCourse) {
        let whole = OverviewChartGeometry.value(course.borrowed) ?? 0
        let ends = !course.planned.isEmpty
        let days = Double(course.opened.days(to: course.planned.last?.date ?? course.today))
        let place = { (elapsed: Int) in days > 0 ? min(max(Double(elapsed) / days, 0), 1) : 1 }
        let steps = (course.recorded + course.planned).map { level in
            Tread(
                start: place(course.opened.days(to: level.date)),
                level: whole > 0 ? min(max((OverviewChartGeometry.value(level.left) ?? 0) / whole, 0), 1) : 0)
        }
        self.init(
            treads: [Tread(start: 0, level: 1)] + steps, today: place(course.opened.days(to: course.today)), ends: ends)
    }

    func level(at place: Double) -> Double { treads.last { $0.start <= place }?.level ?? 1 }

    func step(at place: Double, reach: Double = 0) -> Int? {
        let place = treads.last.map { place >= $0.start - reach ? max(place, $0.start) : place } ?? place
        guard let index = treads.lastIndex(where: { $0.start <= place }), index > 0 else { return nil }
        return index - 1
    }

    static func corners(
        from old: Self, to new: Self, progress: Double, in range: ClosedRange<Double>
    ) -> [Corner] {
        let starts = Set((old.treads + new.treads).map(\.start)).filter { range.contains($0) }.sorted()
        var corners: [Corner] = []
        var level = mix(old.level(at: range.lowerBound), new.level(at: range.lowerBound), progress)
        corners.append(.init(place: range.lowerBound, level: level))
        for start in starts where start > range.lowerBound {
            corners.append(.init(place: start, level: level))
            level = mix(old.level(at: start), new.level(at: start), progress)
            corners.append(.init(place: start, level: level))
        }
        corners.append(.init(place: range.upperBound, level: level))
        return corners
    }

    static func mix(_ old: Double, _ new: Double, _ progress: Double) -> Double { old + (new - old) * progress }
}
