import SwiftUI
import Testing

@testable import VeyrandiUI

@Suite("Threads of an investment holding")
struct NativeHoldingThreadsTests {
    private static let width = 340.0
    private static let whole = NativeHoldingThreads(
        held: .init(paid: 50, value: 70), sold: .init(paid: 17, value: 25), income: 5)

    private func layout(_ threads: NativeHoldingThreads) -> NativeHoldingThreadsLayout {
        .init(threads: threads, pitch: 4.4)
    }

    private func between(
        _ first: NativeHoldingThreads, _ last: NativeHoldingThreads, at part: Double
    ) -> NativeHoldingThreads {
        var result = first
        var change = last.animatableData - first.animatableData
        change.scale(by: part)
        result.animatableData = first.animatableData + change
        return result
    }

    @Test("The larger side has all the threads and the other side has its proportion")
    func amountsMakeTheThreads() {
        let gain = NativeHoldingThreads(held: .init(paid: 50, value: 75), sold: nil, income: 0).held
        #expect([gain.kept, gain.gained, gain.lost] == [16, 8, 0])
        let loss = NativeHoldingThreads(held: .init(paid: 60, value: 40), sold: nil, income: 0).held
        #expect([loss.kept, loss.gained, loss.lost] == [16, 0, 8])
        let small = NativeHoldingThreads(held: .init(paid: 1000, value: 1000.01), sold: nil, income: 0).held
        #expect(small.gained == 1)
        let even = NativeHoldingThreads(held: .init(paid: 50, value: 50), sold: nil, income: 0).held
        #expect([even.kept, even.gained, even.lost] == [24, 0, 0])
    }

    @Test("An unknown price or cost keeps its side open and shows no gain and no loss")
    func unknownAmountsAreNotZero() {
        let unpriced = NativeHoldingThreads(held: .init(paid: 50, value: nil), sold: nil, income: 0)
        #expect([unpriced.held.kept, unpriced.held.gained, unpriced.held.lost] == [24, 0, 0])
        #expect(unpriced.held.priced == 0 && unpriced.held.costed == 1)
        let lines = layout(unpriced).lines(.held, width: Self.width)
        #expect(lines.filter { $0.role == .paid }.allSatisfy { ($0.points.last?.x ?? 0) <= Self.width / 2 })
        #expect(lines.filter { $0.role == .unknown }.count == 24)
        let uncosted = NativeHoldingThreads(held: .init(paid: nil, value: 50), sold: nil, income: 0)
        #expect(uncosted.held.costed == 0 && uncosted.held.lost == 0 && uncosted.held.gained == 0)
        #expect(!NativeHoldingThreads(held: .init(paid: nil, value: nil), sold: nil, income: 0).isEmpty)
        let gift = NativeHoldingThreads(held: .init(paid: 0, value: nil), sold: nil, income: 0)
        #expect(!gift.isEmpty && gift.held.priced == 0 && gift.held.gained == 0)
        #expect(NativeHoldingThreads(held: nil, sold: nil, income: 0).isEmpty)
    }

    @Test("The threads stay in the frame during each step of a change")
    func changeStaysInTheFrame() {
        let states = [
            Self.whole, .init(held: .init(paid: 50, value: 35), sold: nil, income: 0),
            .init(held: .init(paid: 10, value: 100), sold: nil, income: 0),
            .init(held: nil, sold: .init(paid: 60, value: 40), income: 8), .hidden,
        ]
        for first in states {
            for last in states {
                for part in [0, 0.1, 0.3, 0.5, 0.9, 1] {
                    let layout = layout(between(first, last, at: part))
                    let points = NativeHoldingPart.allCases.flatMap { layout.lines($0, width: Self.width) }
                        .flatMap(\.points)
                    #expect(points.allSatisfy { (-0.001...Self.width + 0.001).contains($0.x) })
                    #expect(points.allSatisfy { (-0.001...layout.height + 0.001).contains($0.y) })
                }
            }
        }
    }

    @Test("The threads of a gain do not cross and end above the paid threads")
    func gainThreadsDoNotCross() throws {
        let lines = layout(.init(held: .init(paid: 50, value: 75), sold: nil, income: 0))
            .lines(.held, width: Self.width)
        let gains = lines.filter { $0.role == .gained }
        let top = try #require(lines.filter { $0.role == .paid }.compactMap(\.points.first?.y).min())
        #expect(gains.count == 8)
        for (lower, upper) in zip(gains, gains.dropFirst()) {
            let (below, above) = (try #require(lower.points.last), try #require(upper.points.last))
            #expect(above.y < below.y && below.y < top)
            #expect(try #require(upper.points.first).x < (try #require(lower.points.first)).x)
        }
    }

    @Test("Only the threads of a sale and of income end with a head")
    func endedMoneyHasAHead() {
        let layout = layout(Self.whole)
        #expect(layout.lines(.held, width: Self.width).allSatisfy { !$0.ends })
        #expect(layout.lines(.sold, width: Self.width).filter { $0.role != .lost }.allSatisfy { $0.ends })
        #expect(layout.lines(.income, width: Self.width).allSatisfy { $0.ends })
    }
}
