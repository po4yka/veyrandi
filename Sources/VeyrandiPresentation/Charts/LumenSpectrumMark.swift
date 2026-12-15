public import SwiftUI

public struct LumenSpectrumMark: View {
    let layout: LumenSpectrumLayout
    let colors: [Color]
    let state: LumenSpectrumState
    let focus: Int?
    @Environment(\.colorScheme) private var scheme
    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scene
    @ScaledMetric(relativeTo: .body) private var line = LumenThreadPaint.line

    public init(layout: LumenSpectrumLayout, colors: [Color], state: LumenSpectrumState, focus: Int?) {
        self.layout = layout
        self.colors = colors
        self.state = state
        self.focus = focus
    }

    public var body: some View {
        let kit = LumenThreadPaint(
            ink: Color("ShellChartInk", bundle: .presentation), tint: Color("ShellTint", bundle: .presentation),
            dark: scheme == .dark, plain: contrast == .increased, line: min(line, LumenSpectrumLayout.pitch - 0.5))
        let figure = LumenSpectrumFigure(
            layout: layout, vector: LumenSpectrumFigure.vector(layout: layout), colors: colors)
        let paint = LumenSpectrumPaint(figure: figure, kit: kit, state: state, focus: focus, settled: true)
        ZStack {
            Canvas { context, _ in paint.drawGlow(in: &context) }
            Canvas { context, _ in paint.drawThreads(in: &context) }
            if !reduceMotion && scene == .active && state == .shares && contrast != .increased && focus != nil {
                TimelineView(.animation(minimumInterval: 1.0 / 30)) { tick in
                    Canvas { context, _ in paint.drawLight(at: tick.date.timeIntervalSinceReferenceDate, in: &context) }
                }
            }
        }.accessibilityHidden(true)
    }
}
