import CoreGraphics
import Testing

@testable import VeyrandiUI

@Suite("Overview block columns")
@MainActor
struct NativeBlockFlowTests {
    @Test(
        "Columns follow the width: two on an 11-inch and a 13-inch iPad, one at xxL beside a sidebar, one on a phone",
        arguments: [
            (794.0, 380.0, 2), (1060.0, 380.0, 2), (834.0, 456.0, 1), (335.0, 380.0, 1), (1154.0, 456.0, 2),
        ] as [(CGFloat, CGFloat, Int)])
    func blockColumns(width: CGFloat, minimum: CGFloat, columns: Int) {
        #expect(NativeBlockFlow.columns(width: width, minimum: minimum, spacing: 24) == columns)
    }

    @Test("Tiles fit three across at 180 pt, and the limit keeps one strip of three by two")
    func tileColumns() {
        #expect(NativeBlockFlow.columns(width: 794, minimum: 180, spacing: 12, limit: 3) == 3)
        #expect(NativeBlockFlow.columns(width: 400, minimum: 180, spacing: 12, limit: 3) == 2)
    }

    @Test("Blocks flow row by row, a spanning block takes a row, and an empty block takes no place")
    func blockFlow() throws {
        func block(_ height: CGFloat, spans: Bool = false) -> NativeBlockFlow.Block {
            .init(spans: spans) { _ in height }
        }
        let flow = NativeBlockFlow.frames(
            width: 820, minimumColumn: 380, spacing: 20,
            blocks: [block(100, spans: true), block(50), block(0), block(70), block(40), block(30, spans: true)])
        #expect(flow.frames[0] == CGRect(x: 0, y: 0, width: 820, height: 100))
        #expect(flow.frames[1] == CGRect(x: 0, y: 120, width: 400, height: 50))
        #expect(flow.frames[2] == nil)
        #expect(flow.frames[3] == CGRect(x: 420, y: 120, width: 400, height: 70))
        #expect(flow.frames[4] == CGRect(x: 0, y: 210, width: 400, height: 40))
        #expect(flow.frames[5] == CGRect(x: 0, y: 270, width: 820, height: 30))
        #expect(flow.height == 300)
    }

    @Test("One column keeps each block in its own row with the whole width")
    func oneColumn() {
        let flow = NativeBlockFlow.frames(
            width: 335, minimumColumn: 380, spacing: 28,
            blocks: [.init(spans: false) { _ in 10 }, .init(spans: false) { _ in 20 }])
        #expect(flow.frames[0] == CGRect(x: 0, y: 0, width: 335, height: 10))
        #expect(flow.frames[1] == CGRect(x: 0, y: 38, width: 335, height: 20))
        #expect(flow.height == 58)
    }
}
