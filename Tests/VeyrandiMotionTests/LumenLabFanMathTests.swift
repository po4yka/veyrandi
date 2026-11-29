#if DEBUG
    import Foundation
    import Testing
    @testable import VeyrandiUI

    @Suite("Lumen lab fan math (docs/design/lumen-elements-spectrum.md)")
    struct LumenLabFanMathTests {
        static let sample = [752.5, 310.2, 188.4, 96.1, 83.77]
        static let sets: [[Double]] = [
            sample, [100], [96, 1, 1, 1, 1], [20, 20, 20, 20, 20], [50, 50], [40, 30, 20, 10], [70, 10, 10, 5, 5],
            [34, 33, 33], [60, 25, 10, 4, 1], [45, 45, 4, 3, 3], [55, 40, 2, 2, 1],
        ]
        static let widths = [320.0, 350, 362, 400, 520]

        static func layouts(_ form: LumenLabFanForm) -> [LumenLabFanLayout] {
            sets.flatMap { amounts in
                widths.map {
                    LumenLabFanLayout(
                        counts: LumenLabFanShares.threads(amounts), width: $0, form: form, row: form == .wide ? 24 : 44)
                }
            }
        }

        static func apart(_ first: [CGPoint], _ second: [CGPoint]) -> Double {
            var least = Double.infinity
            for point in first {
                for index in 1..<second.count {
                    let (start, end) = (second[index - 1], second[index])
                    let (run, rise) = (end.x - start.x, end.y - start.y)
                    let size = run * run + rise * rise
                    let part =
                        size > 0 ? min(max(((point.x - start.x) * run + (point.y - start.y) * rise) / size, 0), 1) : 0
                    least = min(least, hypot(point.x - start.x - run * part, point.y - start.y - rise * part))
                }
            }
            return least
        }

        @Test("Each group with an amount has one thread or more, and the threads add up to 24")
        func threadCounts() {
            #expect(LumenLabFanShares.threads(Self.sample) == [13, 5, 3, 2, 1])
            #expect(LumenLabFanShares.threads([61, 25, 9, 4, 1]) == [14, 6, 2, 1, 1])
            #expect(LumenLabFanShares.threads([96, 1, 1, 1, 1]) == [20, 1, 1, 1, 1])
            #expect(LumenLabFanShares.threads([100, 0]) == [24, 0])
            #expect(LumenLabFanShares.threads([0, 0]) == [0, 0])
            for amounts in Self.sets {
                let counts = LumenLabFanShares.threads(amounts)
                #expect(counts.reduce(0, +) == LumenLabThread.count)
                #expect(zip(amounts, counts).allSatisfy { $0 <= 0 || $1 >= 1 })
            }
        }

        @Test("With no least count, a group with no thread keeps its row")
        func rowWithNoThread() {
            let amounts = [860, 420, 120, 22, 8.97]
            let counts = LumenLabFanShares.threads(amounts, least: false)
            #expect(counts == [15, 7, 2, 0, 0])
            #expect(LumenLabFanShares.threads(amounts) == [13, 7, 2, 1, 1])
            let layout = LumenLabFanLayout(counts: counts, width: 350, form: .prism, row: 44, keep: [3, 4])
            #expect(layout.shown == [0, 1, 2])
            #expect(layout.listed == [0, 1, 2, 3, 4])
            #expect(abs(layout.height - 222.2) < 1e-9)
            #expect(abs(LumenLabFanLayout(counts: counts, width: 350, form: .prism, row: 44).height - 134.2) < 1e-9)
        }

        @Test("The whole percents of one total add up to 100")
        func percents() {
            #expect(LumenLabFanShares.whole(Self.sample, into: 100) == [52, 22, 13, 7, 6])
            for amounts in Self.sets {
                #expect(LumenLabFanShares.whole(amounts, into: 100).reduce(0, +) == 100)
            }
        }

        @Test("The curve starts and ends level and rises without a turn back")
        func curve() {
            #expect(LumenLabFanLayout.ease(0) == 0)
            #expect(abs(LumenLabFanLayout.ease(1) - 1) < 1e-12)
            #expect(LumenLabFanLayout.slope(0) == 0)
            #expect(LumenLabFanLayout.slope(1) == 0)
            let parts = stride(from: 0.0, through: 1.0, by: 0.01).map { LumenLabFanLayout.ease($0) }
            #expect(zip(parts, parts.dropFirst()).allSatisfy { $0 <= $1 })
            let step = 1e-5
            for part in stride(from: 0.05, through: 0.95, by: 0.05) {
                let rate = (LumenLabFanLayout.ease(part + step) - LumenLabFanLayout.ease(part - step)) / (2 * step)
                #expect(abs(rate - LumenLabFanLayout.slope(part)) < 1e-4)
            }
        }

        @Test("No thread comes nearer to the next thread than one pitch", arguments: LumenLabFanForm.allCases)
        func threadsKeepTheirPitch(form: LumenLabFanForm) {
            for layout in Self.layouts(form) {
                let threads = (0..<LumenLabThread.count).map { layout.fan($0) }
                for index in 1..<threads.count {
                    let least = min(
                        Self.apart(threads[index - 1], threads[index]), Self.apart(threads[index], threads[index - 1]))
                    #expect(least > LumenLabFanLayout.pitch * 0.97)
                }
            }
        }

        @Test("Each thread stays in the mark and ends at the row of its group", arguments: LumenLabFanForm.allCases)
        func threadsEndAtTheirRows(form: LumenLabFanForm) {
            for layout in Self.layouts(form) {
                #expect(layout.finish > layout.start(layout.shown[0]) + 80)
                for thread in 0..<LumenLabThread.count {
                    let points = layout.fan(thread)
                    #expect(points.allSatisfy { $0.y >= 1 && $0.y <= layout.height - 1 })
                    #expect(zip(points, points.dropFirst()).allSatisfy { $0.x <= $1.x })
                    let group = layout.group(of: thread)
                    #expect(layout.band(group).contains(points[points.count - 1].y))
                    #expect(layout.group(at: CGPoint(x: layout.finish + 20, y: points[points.count - 1].y)) == group)
                    #expect(layout.group(at: points[points.count - 4]) == group)
                }
            }
        }

        @Test("A fan beside its rows is not steeper than 45 degrees on a phone")
        func slopeLimit() {
            for layout in Self.layouts(.prism) {
                let lean = layout.shown.map { abs(layout.lean($0, at: 0.5)) }.max() ?? 0
                #expect(lean < 1)
            }
            for layout in Self.layouts(.wide) {
                let lean = layout.shown.map { abs(layout.lean($0, at: 0.5)) }.max() ?? 0
                #expect(lean < 0.5)
            }
        }

        @Test("The hidden form has the same geometry for each set of amounts")
        func hiddenLeaksNothing() {
            let first = LumenLabFanShares.hidden(groups: 5)
            #expect(first == LumenLabFanShares.hidden(groups: 5))
            #expect(Set(first.prefix(4)).count == 1)
            #expect(LumenLabFanShares.hidden(groups: 1) == [LumenLabThread.count])
        }
    }
#endif
