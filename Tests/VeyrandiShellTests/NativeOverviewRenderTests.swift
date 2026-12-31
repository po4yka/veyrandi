#if os(macOS)
    import SwiftUI
    import Testing
    import VeyrandiPresentation
    @testable import VeyrandiUI

    @MainActor
    struct NativeOverviewRenderTests {
        private func bands(
            weights: [Double], income: Double, shown: Int?, scheme: ColorScheme = .light,
            direction: LayoutDirection = .leftToRight
        ) throws -> PresentationRender {
            let view = HStack(spacing: 0) {
                Color.clear.frame(width: 10, height: 80)
                    .anchorPreference(key: NativeOverviewFlowAnchors.self, value: .bounds) { [0: $0] }
                Spacer()
                VStack(spacing: 20) {
                    ForEach(1...2, id: \.self) { index in
                        Color.clear.frame(width: 10, height: 30)
                            .anchorPreference(key: NativeOverviewFlowAnchors.self, value: .bounds) { [index: $0] }
                    }
                }
            }
            .frame(width: 240, height: 80)
            .backgroundPreferenceValue(NativeOverviewFlowAnchors.self) { anchors in
                NativeOverviewFlowBands(
                    anchors: anchors, weights: weights, source: .blue, incomeShare: income,
                    shortfall: .red, targets: [.green, .orange], shown: shown)
            }
            .background {
                Canvas { context, size in
                    context.blendMode = .copy
                    context.fill(Path(CGRect(origin: .zero, size: size)), with: .color(.clear))
                }
            }
            .environment(\.colorScheme, scheme)
            .environment(\.layoutDirection, direction)
            return try PresentationRender(view)
        }

        @Test func flowConnectsOnlyVisiblePositiveDestinations() throws {
            let full = try bands(weights: [1, 1], income: 1, shown: nil)
            let first = try bands(weights: [1, 1], income: 1, shown: 1)
            let empty = try bands(weights: [0, 0], income: 0, shown: nil)
            let unrevealed = try bands(weights: [1, 1], income: 1, shown: 0)
            #expect(full.alpha(column: 200, row: 64) > 0)
            #expect(full.alpha(column: 200, row: 14) > 0)
            #expect(full.alpha(column: 200, row: 40) == 0)
            #expect(first.alpha(column: 200, row: 64) == 0)
            #expect(first.alpha(column: 200, row: 14) > 0)
            #expect(empty.pixels.allSatisfy { $0 == 0 })
            #expect(unrevealed.pixels == empty.pixels)
        }

        @Test func rightToLeftFlowRunsFromTheTrailingSource() throws {
            let flow = try bands(weights: [1, 1], income: 1, shown: nil, direction: .rightToLeft)
            let first = try bands(weights: [1, 1], income: 1, shown: 1, direction: .rightToLeft)
            #expect(flow.alpha(column: 39, row: 64) > 0)
            #expect(flow.alpha(column: 39, row: 14) > 0)
            #expect(flow.alpha(column: 39, row: 40) == 0)
            #expect(first.alpha(column: 39, row: 64) == 0)
            #expect(first.alpha(column: 39, row: 14) > 0)
            let source = flow.color(column: 219, row: 19)
            let target = flow.color(column: 20, row: 14)
            #expect(source[2] > source[1])
            #expect(target[1] > target[2])
        }

        @Test func shortfallChangesTheUnfundedSourceOnly() throws {
            let covered = try bands(weights: [1, 1], income: 1, shown: nil, scheme: .dark)
            let partial = try bands(weights: [1, 1], income: 0.5, shown: nil, scheme: .dark)
            let source = partial.color(column: 20, row: 59)
            #expect(source[0] > source[2])
            #expect(covered.color(column: 20, row: 59)[2] > source[2])
            #expect(covered.color(column: 20, row: 19) == partial.color(column: 20, row: 19))
        }

        @Test func tilesUseTallestRowAndHonorSingleColumn() throws {
            func tiles(_ single: Bool) throws -> PresentationRender {
                try PresentationRender(
                    NativeOverviewTileLayout(minimumWidth: 100, maximumColumns: 2, singleColumn: single) {
                        Color.red.frame(height: 20)
                        Color.blue.frame(height: 40)
                        Color.green.frame(height: 30)
                    }.frame(width: 340))
            }
            let grid = try tiles(false)
            let stack = try tiles(true)
            #expect(grid.height == 82)
            #expect(stack.height == 114)
            #expect(grid.alpha(column: 170, row: 19) == 0)
            #expect(grid.alpha(column: 300, row: 19) > 0)
            #expect(grid.alpha(column: 300, row: 71) == 0)
            #expect(stack.alpha(column: 300, row: 103) > 0)
        }

        @Test func wideBlockStartsAfterTheOpenRowAndKeepsItsFullWidth() throws {
            let image = try PresentationRender(
                NativeOverviewBlockLayout(minimumColumn: 100, spacing: 10) {
                    Color.red.frame(height: 20)
                    Color.blue.frame(height: 30).layoutValue(key: NativeOverviewBlockSpans.self, value: true)
                    Color.green.frame(height: 15)
                }.frame(width: 220))
            #expect(image.height == 85)
            #expect(image.alpha(column: 200, row: 9) == 0)
            #expect(image.alpha(column: 200, row: 40) > 0)
            #expect(image.alpha(column: 200, row: 76) == 0)
            #expect(image.alpha(column: 20, row: 76) > 0)
        }
    }
#endif
