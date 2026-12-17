import Testing
import VeyrandiApplication
import VeyrandiCore
@testable import VeyrandiPresentation

@Suite("Lumen hem math (docs/design/lumen-elements-hem.md)")
struct LumenHemMathTests {
    static let growth = zip(
        [21.0, 21.8, 23.1, 22.4, 24.9, 26.2, 27.0, 28.8, 30.1, 31.4, 33.0, 34.6],
        [9.0, 8.8, 8.6, 8.9, 8.2, 8.0, 7.7, 7.5, 7.2, 7.0, 6.8, 6.5]
    ).map { LumenHemSnapshot(assets: $0 * 1000, liabilities: $1 * 1000) }
    static let negative = zip([3.2, 3.4, 3.1, 3.8, 4.1, 4.4], [9.4, 9.1, 8.9, 8.6, 8.2, 7.9])
        .map { LumenHemSnapshot(assets: $0 * 1000, liabilities: $1 * 1000) }

    static func layout(_ snapshots: [LumenHemSnapshot?], width: Double = 362) -> LumenHemLayout {
        LumenHemLayout(snapshots: snapshots, width: width, height: 164)
    }

    static func near(_ left: Double, _ right: Double) -> Bool { abs(left - right) < 1e-6 }

    @Test("History keeps negative net worth, unknown sides and a missing snapshot distinct")
    func historySnapshot() throws {
        let day = try FinancialDate(year: 2026, month: 4, day: 30)
        let assets = try Money("4400", currency: .eur)
        let liabilities = try Money("7900", currency: .eur)
        let net = try Money("-3500", currency: .eur)
        func snapshot(_ value: Money?, assets: Money?, liabilities: Money?) -> LumenHemSnapshot? {
            LumenHemSnapshot(
                NativeNetWorthHistory.Row(
                    date: day, assets: assets, liabilities: liabilities, netWorth: value, exactNetWorth: nil,
                    change: nil, estimates: .exact, changeEstimated: false, isCurrent: false))
        }
        #expect(snapshot(nil, assets: assets, liabilities: nil) == nil)
        #expect(snapshot(net, assets: nil, liabilities: nil) == LumenHemSnapshot(net: -3500))
        let known = try #require(snapshot(net, assets: assets, liabilities: liabilities))
        #expect(known.net == -3500)
        #expect(known.assets == 4400)
        #expect(known.liabilities == 7900)
    }

    @Test("One scale holds the largest assets and the largest liabilities in the height")
    func trueLengths() {
        for snapshots in [Self.growth, Self.negative] {
            let layout = Self.layout(snapshots)
            let assets = snapshots.compactMap(\.assets)
            let liabilities = snapshots.compactMap(\.liabilities)
            let top = max(assets.max() ?? 0, 0)
            let foot = max(liabilities.max() ?? 0, -(snapshots.map(\.net).min() ?? 0))
            #expect(Self.near(layout.unit, (layout.height - LumenHemLayout.pad * 2) / (top + foot)))
            #expect(Self.near(layout.level(top), LumenHemLayout.pad))
            #expect(Self.near(layout.level(-foot), layout.height - LumenHemLayout.pad))
            #expect(Self.near(layout.level(0), layout.zero))
            #expect(layout.zero > LumenHemLayout.pad && layout.zero < layout.height - LumenHemLayout.pad)
        }
    }

    @Test("The part with no light has one length above the hem and below the zero line")
    func offsetParts() throws {
        for snapshots in [Self.growth, Self.negative] {
            let layout = Self.layout(snapshots)
            for snapshot in snapshots {
                let above = try #require(layout.up(snapshot))
                let under = try #require(layout.down(snapshot))
                let offset = min(snapshot.assets ?? 0, snapshot.liabilities ?? 0)
                #expect(Self.near(above.upperBound - above.lowerBound, offset))
                #expect(Self.near(under.upperBound - under.lowerBound, offset))
                #expect(above.lowerBound == max(snapshot.net, 0))
                #expect(under.upperBound == min(snapshot.net, 0))
            }
        }
    }

    @Test("A ray is a snapshot, and a thread between two rays follows the hem")
    func threads() {
        let layout = Self.layout(Self.growth)
        let threads = layout.threads
        let rays = threads.filter { $0.ray != nil }
        #expect(rays.count == Self.growth.count)
        for thread in rays {
            let index = thread.ray ?? 0
            #expect(thread.fold == 1)
            #expect(thread.place == layout.place(index))
            #expect(thread.value == Self.growth[index].net)
        }
        #expect(threads.allSatisfy { $0.fold > 0 && $0.fold <= 1 })
        #expect(threads.allSatisfy { $0.place >= 0 && $0.place <= layout.width })
        #expect(zip(threads, threads.dropFirst()).allSatisfy { $0.place < $1.place })
        let nets = Self.growth.map(\.net)
        let (least, most) = (nets.min() ?? 0, nets.max() ?? 0)
        #expect(threads.allSatisfy { $0.value >= least && $0.value <= most })
        let middle = threads.filter { $0.ray == nil }.map(\.fold).min() ?? 0
        #expect(middle < LumenHemLayout.base + 0.05)
    }

    @Test("An incomplete snapshot breaks the hem and gets no thread")
    func gap() {
        var snapshots: [LumenHemSnapshot?] = Self.growth
        snapshots[5] = nil
        let layout = Self.layout(snapshots)
        #expect(layout.runs == [[0, 1, 2, 3, 4], [6, 7, 8, 9, 10, 11]])
        let open = (layout.place(4) + 1e-6)...(layout.place(6) - 1e-6)
        #expect(layout.threads.allSatisfy { !open.contains($0.place) })
        #expect(layout.threads.filter { $0.ray != nil }.count == 11)
    }

    @Test("One snapshot, a small liability, and 60 snapshots keep a form")
    func edges() throws {
        let single = Self.layout([LumenHemSnapshot(assets: 21000, liabilities: 9000)])
        #expect(single.runs == [[0]])
        #expect(single.threads.count == 1)
        let pair = Self.layout(Array(Self.growth.prefix(2)))
        #expect(pair.threads.count == 2)
        #expect(Self.layout(Array(Self.growth.prefix(3))).threads.count > 3)
        #expect(abs(single.place(0) - single.width / 2) < 0.5)
        #expect(single.step * 3 == (single.step * 3).rounded())
        let small = LumenHemSnapshot(assets: 34600, liabilities: 200)
        let layout = Self.layout([LumenHemSnapshot(assets: 21000, liabilities: 500), small])
        let under = try #require(layout.down(small))
        #expect((under.upperBound - under.lowerBound) * layout.unit >= LumenHemLayout.least - 1e-6)
        let long = (0..<60).map {
            LumenHemSnapshot(assets: 9000 + 420 * Double($0), liabilities: 14000 - 160 * Double($0))
        }
        let many = Self.layout(long).threads
        #expect(many.filter { $0.ray != nil }.count == 60)
        #expect(many.count < 220)
        #expect(Self.layout([]).threads.isEmpty)
        #expect(Self.layout([]).unit == 0)
    }

    @Test("A long range makes the parts with no light thin")
    func thin() {
        #expect(!Self.layout(Self.growth).thin)
        let long = (0..<60).map { LumenHemSnapshot(assets: 9000 + 420 * Double($0), liabilities: 14000) }
        #expect(Self.layout(long).thin)
        #expect(!Self.layout(Array(long.prefix(LumenHemLayout.thinFrom))).thin)
    }

    @Test("A range shows its own snapshots on its own scale")
    func range() {
        let whole = Self.layout(Self.growth)
        var recent = Self.layout(Self.growth)
        recent.first = 9
        #expect(recent.threads.filter { $0.ray != nil }.map { $0.ray ?? 0 } == [9, 10, 11])
        #expect(recent.unit > whole.unit)
        #expect(recent.place(9) >= LumenHemLayout.inset && recent.place(9) < recent.width / 4)
        #expect(recent.place(11) <= recent.width - LumenHemLayout.inset + 2)
        #expect(recent.place(8) < 0)
        let top = Self.growth.suffix(3).compactMap(\.assets).max() ?? 0
        #expect(Self.near(recent.level(top), LumenHemLayout.pad))
        #expect(whole.level(top) >= LumenHemLayout.pad - 1e-6)
        recent.first = 40
        #expect(recent.threads.count == 1)
    }

    @Test("A change of range moves each ray from its old place to its new place")
    func change() {
        let whole = Self.layout(Self.growth)
        var recent = Self.layout(Self.growth)
        recent.first = 9
        let target = recent
        recent.held = whole.rest.mixed(with: target.rest, by: 0)
        #expect((0...11).allSatisfy { Self.near(recent.place($0), whole.place($0)) })
        #expect(recent.threads.filter { $0.ray != nil }.count == 12)
        #expect(Self.near(recent.unit, whole.unit) && Self.near(recent.zero, whole.zero))
        recent.held = whole.rest.mixed(with: target.rest, by: 1)
        #expect((9...11).allSatisfy { Self.near(recent.place($0), target.place($0)) })
        #expect(Self.near(recent.unit, target.unit))
        var last = whole.place(10)
        for part in stride(from: 0.1, through: 1.0, by: 0.1) {
            recent.held = whole.rest.mixed(with: target.rest, by: part)
            #expect(recent.place(10) <= last + 1e-9)
            #expect(recent.unit > 0 && recent.step > 0 && recent.count >= 1)
            #expect(recent.threads.allSatisfy { $0.fold > 0 && $0.fold <= 1 })
            last = recent.place(10)
        }
    }

    @Test("A reversal keeps the position and height of each snapshot")
    func reverseRange() {
        let whole = Self.layout(Self.growth)
        var recent = whole
        recent.first = 9
        for fraction in [0.1, 0.3, 0.5, 0.9] {
            var forward = recent
            var reverse = whole
            forward.held = whole.rest.mixed(with: recent.rest, by: fraction)
            reverse.held = recent.rest.mixed(with: whole.rest, by: 1 - fraction)
            for (index, item) in Self.growth.enumerated() {
                #expect(Self.near(forward.place(index), reverse.place(index)))
                #expect(Self.near(forward.level(item.net), reverse.level(item.net)))
            }
        }
    }

    @Test("The light goes one time from the oldest snapshot to the newest and then rests")
    func light() {
        let turns = stride(from: 0.0, through: 20, by: 0.1).map(LumenHemLight.turn)
        #expect(turns.allSatisfy { $0 >= 0 && $0 < 1 })
        #expect(LumenHemLight.turn(time: -1) == 0)
        #expect(LumenHemLight.front(turn: 0) == 0)
        #expect(Self.near(LumenHemLight.front(turn: LumenHemLight.travel), 1 + LumenHemLight.window))
        #expect(LumenHemLight.front(turn: 0.99) == LumenHemLight.front(turn: LumenHemLight.travel))
        #expect(LumenHemLight.front(turn: 0.2) < LumenHemLight.front(turn: 0.4))
    }

    @Test("The speed of the light stays between half and twice the base speed")
    func speeds() {
        #expect(LumenHemLight.speed([]) == 0)
        #expect(LumenHemLight.speed([21000]) == 0)
        #expect(LumenHemLight.speed([100, 100, 100]) == 0.5)
        #expect(LumenHemLight.speed([100, 200]) == 2)
        let slow = LumenHemLight.speed([12000, 12100, 12200, 12300])
        let fast = LumenHemLight.speed([12000, 12500, 13100, 13800])
        #expect(slow > 0.5 && slow < fast && fast <= 2)
        #expect(LumenHemLight.speed([-900, -400]) == LumenHemLight.speed([900, 400]))
    }

    @Test("The mood of Capital reads the sign of the net worth")
    func mood() {
        #expect(LumenHemLight.mood(net: nil) == .neutral)
        #expect(LumenHemLight.mood(net: 0) == .surplus)
        #expect(LumenHemLight.mood(net: 12) == .surplus)
        #expect(LumenHemLight.mood(net: -1) == .deficit)
        #expect(LumenHemSnapshot(assets: 4000, liabilities: 9000).net == -5000)
    }

    @Test("A snapshot with a net worth and no sides has its lit part and no part with no light")
    func unknownSides() {
        var values: [LumenHemSnapshot?] = Self.growth
        values[4] = LumenHemSnapshot(net: 16700)
        let layout = Self.layout(values)
        let snapshot = LumenHemSnapshot(net: 16700)
        #expect(layout.up(snapshot) == nil && layout.down(snapshot) == nil)
        #expect(layout.threads.contains { $0.ray == 4 && $0.value == 16700 })
        #expect(layout.runs == [Array(0...11)])
        let only = Self.layout([LumenHemSnapshot(net: -500), LumenHemSnapshot(net: -900), LumenHemSnapshot(net: -100)])
        #expect(Self.near(only.level(-900), only.height - LumenHemLayout.pad))
        #expect(Self.near(only.zero, LumenHemLayout.pad))
    }

    @Test("A history with zero in each value puts the zero line at the foot")
    func zeros() {
        let layout = Self.layout([
            LumenHemSnapshot(assets: 0, liabilities: 0), LumenHemSnapshot(assets: 0, liabilities: 0),
            LumenHemSnapshot(assets: 0, liabilities: 0),
        ])
        #expect(layout.unit == 0)
        #expect(layout.zero == layout.height - LumenHemLayout.pad)
        #expect(layout.level(0) == layout.zero)
    }

    @Test("A touch selects the nearest complete snapshot of the range")
    func nearest() {
        var layout = Self.layout(Self.growth)
        #expect(layout.nearest(to: -40) == 0)
        #expect(layout.nearest(to: layout.place(4) + 2) == 4)
        #expect(layout.nearest(to: 4000) == 11)
        layout.first = 9
        #expect(layout.nearest(to: 0) == 9)
        var broken: [LumenHemSnapshot?] = Self.growth
        broken[5] = nil
        let gap = Self.layout(broken)
        #expect([4, 6].contains(gap.nearest(to: gap.place(5)) ?? -1))
        #expect(Self.layout([nil, nil]).nearest(to: 10) == nil)
    }
}
