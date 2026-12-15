#if os(macOS)
    import SwiftUI
    import Testing
    @testable import VeyrandiPresentation
    @testable import VeyrandiUI

    @MainActor
    struct NativeChartRenderTests {
        private let history: [LumenHemSnapshot?] = [
            .init(assets: 20, liabilities: 80), .init(net: -20), nil, .init(net: 0),
            .init(assets: 80, liabilities: 25), .init(assets: 70, liabilities: 35),
        ]

        private func hem(
            _ samples: [LumenHemSnapshot?], hidden: Bool, selection: Int?, dark: Bool = false
        ) throws -> PresentationRender {
            try PresentationRender(
                LumenHemMark(
                    snapshots: samples, tint: .blue, ink: .primary, neutral: .gray, selection: selection,
                    hidden: hidden, hover: { _ in }, select: { _ in }
                )
                .frame(width: 360, height: 160).environment(\.colorScheme, dark ? .dark : .light))
        }

        @Test func hiddenHistoryReplacesValuesGapsAndSelectionWithEqualTracks() throws {
            let empty = [LumenHemSnapshot?](repeating: nil, count: history.count)
            let covered = try hem(history, hidden: true, selection: 4)
            let masked = try hem(empty, hidden: true, selection: nil)
            let shown = try hem(history, hidden: false, selection: nil)
            let selected = try hem(history, hidden: false, selection: 4)
            let dark = try hem(history, hidden: false, selection: 0, dark: true)
            #expect(covered.pixels == masked.pixels)
            #expect(covered.pixels != shown.pixels)
            #expect(selected.pixels != shown.pixels)
            #expect(dark.pixels != selected.pixels)
            #expect(covered.pixels.contains { $0 != 0 })
        }

        @Test func movingHistoryHasLightOnlyOnVisibleThreads() throws {
            let thread = LumenThreadPaint(tint: .blue, dark: true, plain: false, line: 1.4)
            let scene = LumenHemScene(
                snapshots: history, paint: .init(thread: thread, neutral: .gray, scale: 2),
                first: 1, selection: 4, hidden: false, from: 0, part: 0.5)
            #expect(scene.moving)
            #expect(scene.speed > 0)
            #expect(scene.resting.selection == nil)
            func hot(_ value: LumenHemScene) throws -> PresentationRender {
                try PresentationRender(
                    Canvas { context, size in value.draw(.hot, in: &context, size: size) }.frame(
                        width: 360, height: 160))
            }
            let glow = try hot(scene)
            var hidden = scene
            hidden.hidden = true
            let covered = try hot(hidden)
            #expect(glow.pixels.contains { $0 > 0 })
            #expect(covered.pixels.allSatisfy { $0 == 0 })
        }

        private var layout: LumenSpectrumLayout {
            .init(counts: LumenSpectrumShares.threads([55, 30, 15]), width: 380, row: 44)
        }

        @Test func hiddenSpectrumDoesNotRevealCategoryColorsOrFocus() throws {
            func render(
                _ state: LumenSpectrumState, _ colors: [Color], focus: Int?
            ) throws -> PresentationRender {
                try PresentationRender(
                    LumenSpectrumMark(layout: layout, colors: colors, state: state, focus: focus)
                        .frame(width: layout.width, height: layout.height).environment(\.colorScheme, .dark))
            }
            let colors: [Color] = [.red, .green, .blue]
            let covered = try render(.hidden, colors, focus: 1)
            let neutral = try render(.hidden, [], focus: nil)
            let selected = try render(.shares, colors, focus: 1)
            let full = try render(.shares, colors, focus: nil)
            #expect(covered.pixels == neutral.pixels)
            #expect(full.pixels != covered.pixels)
            #expect(selected.pixels != full.pixels)
        }

        @Test func spectrumInterpolatesEveryThreadAndStopsLightAtRest() throws {
            let vector = LumenSpectrumFigure.vector(layout: layout)
            var half = vector - .zero
            half.scale(by: 0.5)
            #expect(half + half == vector)
            #expect(half.magnitudeSquared > 0)
            let figure = LumenSpectrumFigure(layout: layout, vector: vector, colors: [.red, .blue, .green])
            #expect(figure.lines.count == LumenSpectrumShares.count)
            #expect(figure.lines.first == layout.fan(0))
            func light(_ time: Double, plain: Bool = false) throws -> PresentationRender {
                let kit = LumenThreadPaint(tint: .blue, dark: true, plain: plain, line: 1.4)
                let paint = LumenSpectrumPaint(figure: figure, kit: kit, state: .shares, focus: 1, settled: true)
                return try PresentationRender(
                    Canvas { context, _ in paint.drawLight(at: time, in: &context) }
                        .frame(width: layout.width, height: layout.height))
            }
            let moving = try light(LumenSpectrumLayout.cycle * 0.48)
            let idle = try light(LumenSpectrumLayout.cycle * 0.95)
            let contrast = try light(LumenSpectrumLayout.cycle * 0.48, plain: true)
            #expect(moving.pixels.contains { $0 > 0 })
            #expect(idle.pixels.allSatisfy { $0 == 0 })
            #expect(contrast.pixels == idle.pixels)
        }

        @Test func increasedContrastOutlinesOnlyTheSelectedSpectrumGroup() throws {
            let figure = LumenSpectrumFigure(
                layout: layout, vector: LumenSpectrumFigure.vector(layout: layout),
                colors: [.red, .green, .blue])
            let kit = LumenThreadPaint(ink: .black, tint: .blue, dark: false, plain: true, line: 1.4)
            func image(_ focus: Int?) throws -> PresentationRender {
                let paint = LumenSpectrumPaint(figure: figure, kit: kit, state: .shares, focus: focus, settled: true)
                return try PresentationRender(
                    Canvas { context, _ in paint.drawThreads(in: &context) }
                        .frame(width: layout.width, height: layout.height))
            }
            let selected = try image(1)
            let full = try image(nil)
            let head = figure.head(1)
            let column = Int(head.midX), row = Int(head.midY)
            #expect(selected.color(column: column, row: row) == full.color(column: column, row: row))
            #expect(selected.pixels != full.pixels)
        }
    }
#endif
