public import SwiftUI

public struct LumenSpectrumMark: View {
    let layout: LumenSpectrumLayout
    let colors: [Color]
    let state: LumenSpectrumState
    let focus: Int?
    @Environment(\.colorScheme) private var scheme
    @Environment(\.colorSchemeContrast) private var contrast
    @ScaledMetric(relativeTo: .body) private var line = LumenThreadPaint.line

    public init(layout: LumenSpectrumLayout, colors: [Color], state: LumenSpectrumState, focus: Int?) {
        self.layout = layout
        self.colors = colors
        self.state = state
        self.focus = focus
    }

    public var body: some View {
        let kit = LumenThreadPaint(
            ink: Color("ShellChartInk", bundle: .presentation), tint: Color("ShellMark", bundle: .presentation),
            dark: scheme == .dark, plain: contrast == .increased, line: min(line, LumenSpectrumLayout.pitch - 0.5))
        let figure = LumenSpectrumFigure(
            layout: layout, vector: LumenSpectrumFigure.vector(layout: layout), colors: colors)
        let paint = LumenSpectrumPaint(figure: figure, kit: kit, state: state, focus: focus)
        Canvas { context, _ in paint.drawThreads(in: &context) }
            .accessibilityHidden(true)
    }
}
