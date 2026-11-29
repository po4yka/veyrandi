#if DEBUG
    import Foundation
    import Testing
    @testable import VeyrandiUI

    @Suite("Lumen lab hem math (docs/design/lumen-elements-hem.md)")
    struct LumenLabHemMathTests {
        static let growth = zip(
            [21.0, 21.8, 23.1, 22.4, 24.9, 26.2, 27.0, 28.8, 30.1, 31.4, 33.0, 34.6],
            [9.0, 8.8, 8.6, 8.9, 8.2, 8.0, 7.7, 7.5, 7.2, 7.0, 6.8, 6.5]
        ).map { LumenLabSnapshot(assets: $0 * 1000, liabilities: $1 * 1000) }
        static let negative = zip([3.2, 3.4, 3.1, 3.8, 4.1, 4.4], [9.4, 9.1, 8.9, 8.6, 8.2, 7.9])
            .map { LumenLabSnapshot(assets: $0 * 1000, liabilities: $1 * 1000) }

        static func layout(_ snapshots: [LumenLabSnapshot?], width: Double = 362) -> LumenLabHemLayout {
            LumenLabHemLayout(snapshots: snapshots, width: width, height: 164)
        }

        static func near(_ left: Double, _ right: Double) -> Bool { abs(left - right) < 1e-6 }

        @Test("Each snapshot has its true lengths on one scale")
        func trueLengths() {
            for snapshots in [Self.growth, Self.negative] {
                let layout = Self.layout(snapshots)
                #expect(layout.unit > 0)
                for snapshot in snapshots {
                    #expect(Self.near(layout.zero - layout.level(snapshot.assets), snapshot.assets * layout.unit))
                    #expect(
                        Self.near(layout.level(-snapshot.liabilities) - layout.zero, snapshot.liabilities * layout.unit)
                    )
                    #expect(layout.level(snapshot.assets) >= LumenLabHemLayout.pad - 1e-6)
                    #expect(layout.level(-snapshot.liabilities) <= layout.height - LumenLabHemLayout.pad + 1e-6)
                    #expect(layout.level(snapshot.net) <= layout.height - LumenLabHemLayout.pad + 1e-6)
                }
            }
        }

        @Test("The part with no light has one length above the hem and below the zero line")
        func offsetParts() throws {
            for snapshots in [Self.growth, Self.negative] {
                let layout = Self.layout(snapshots)
                for snapshot in snapshots {
                    let above = try #require(layout.up(snapshot))
                    let under = try #require(layout.down(snapshot))
                    let offset = min(snapshot.assets, snapshot.liabilities)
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
            #expect(middle < LumenLabHemLayout.base + 0.05)
        }

        @Test("An incomplete snapshot breaks the hem and gets no thread")
        func gap() {
            var snapshots: [LumenLabSnapshot?] = Self.growth
            snapshots[5] = nil
            let layout = Self.layout(snapshots)
            #expect(layout.runs == [[0, 1, 2, 3, 4], [6, 7, 8, 9, 10, 11]])
            let open = (layout.place(4) + 1e-6)...(layout.place(6) - 1e-6)
            #expect(layout.threads.allSatisfy { !open.contains($0.place) })
            #expect(layout.threads.filter { $0.ray != nil }.count == 11)
        }

        @Test("One snapshot, a small liability, and 60 snapshots keep a form")
        func edges() throws {
            let single = Self.layout([LumenLabSnapshot(assets: 21000, liabilities: 9000)])
            #expect(single.runs == [[0]])
            #expect(single.threads.count == 1)
            let pair = Self.layout(Array(Self.growth.prefix(2)))
            #expect(pair.threads.count == 2)
            #expect(Self.layout(Array(Self.growth.prefix(3))).threads.count > 3)
            #expect(abs(single.place(0) - single.width / 2) < 0.5)
            #expect(single.step * 3 == (single.step * 3).rounded())
            let small = LumenLabSnapshot(assets: 34600, liabilities: 200)
            let layout = Self.layout([LumenLabSnapshot(assets: 21000, liabilities: 500), small])
            let under = try #require(layout.down(small))
            #expect((under.upperBound - under.lowerBound) * layout.unit >= LumenLabHemLayout.least - 1e-6)
            let long = (0..<60).map {
                LumenLabSnapshot(assets: 9000 + 420 * Double($0), liabilities: 14000 - 160 * Double($0))
            }
            let many = Self.layout(long).threads
            #expect(many.filter { $0.ray != nil }.count == 60)
            #expect(many.count < 220)
            #expect(Self.layout([]).threads.isEmpty)
            #expect(Self.layout([]).unit == 0)
        }

        @Test("The band of the hem keeps its limit and the order of two threads", arguments: [false, true])
        func band(dark: Bool) {
            let bases = Array(stride(from: 0.05, through: 1.0, by: 0.05))
            for limit in [0.15, 0.3, 0.5, 4] {
                let most = min(limit, LumenLabHemBand.range.upperBound)
                for gain in stride(from: 0.0, through: 1.0, by: 0.1) {
                    let values = bases.map { LumenLabHemBand.strength($0, gain: gain, limit: limit, dark: dark) }
                    #expect(zip(values, values.dropFirst()).allSatisfy { $0 <= $1 })
                    #expect(zip(bases, values).allSatisfy { abs($1 - $0) <= $0 * most + 1e-9 })
                }
            }
            #expect(LumenLabHemBand.range.contains(LumenHeroBand.limit))
            #expect(LumenLabHemBand.strength(0.4, gain: 0, limit: 0.3, dark: dark) == 0.4)
        }

        @Test("A long range makes the parts with no light thin")
        func thin() {
            #expect(!Self.layout(Self.growth).thin)
            let long = (0..<60).map { LumenLabSnapshot(assets: 9000 + 420 * Double($0), liabilities: 14000) }
            #expect(Self.layout(long).thin)
            #expect(!Self.layout(Array(long.prefix(LumenLabHemLayout.thinFrom))).thin)
        }

        @Test("A range shows its own snapshots on its own scale")
        func range() {
            let whole = Self.layout(Self.growth)
            var recent = Self.layout(Self.growth)
            recent.first = 9
            #expect(recent.threads.filter { $0.ray != nil }.map { $0.ray ?? 0 } == [9, 10, 11])
            #expect(recent.unit > whole.unit)
            #expect(recent.place(9) >= LumenLabHemLayout.inset && recent.place(9) < recent.width / 4)
            #expect(recent.place(11) <= recent.width - LumenLabHemLayout.inset + 2)
            #expect(recent.place(8) < 0)
            for snapshot in Self.growth.suffix(3) {
                #expect(Self.near(recent.zero - recent.level(snapshot.assets), snapshot.assets * recent.unit))
                #expect(recent.level(snapshot.assets) >= LumenLabHemLayout.pad - 1e-6)
            }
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

        @Test("The light goes one time from the oldest snapshot to the newest and then rests")
        func light() {
            #expect(LumenLabHemLight.turn(time: 3, speed: 0) == nil)
            let turns = stride(from: 0.0, through: 20, by: 0.1).compactMap { LumenLabHemLight.turn(time: $0, speed: 1) }
            #expect(turns.allSatisfy { $0 >= 0 && $0 < 1 })
            let fronts = stride(from: 0.0, through: 1, by: 0.01).map { LumenLabHemLight.front(turn: $0) }
            #expect(fronts.first == 0)
            #expect(zip(fronts, fronts.dropFirst()).allSatisfy { $0 <= $1 })
            #expect(LumenLabHemLight.front(turn: LumenLabHemLight.travel) == 1 + LumenLabHemLight.window)
            #expect(LumenLabHemLight.front(turn: 1) == 1 + LumenLabHemLight.window)
            let slow = LumenLabHemLight.turn(time: 1, speed: 0.5) ?? 0
            let fast = LumenLabHemLight.turn(time: 1, speed: 2) ?? 0
            #expect(slow < fast)
        }
    }
#endif
