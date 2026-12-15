#if os(macOS)
    public import SwiftUI

    public struct LumenHemMark: View {
        let snapshots: [LumenHemSnapshot?]
        let tint: Color
        let ink: Color
        let neutral: Color
        let selection: Int?
        let hidden: Bool
        let hover: (Int?) -> Void
        let select: (Int) -> Void
        @Environment(\.colorScheme) private var scheme
        @Environment(\.colorSchemeContrast) private var contrast
        @Environment(\.layoutDirection) private var direction
        @Environment(\.displayScale) private var scale
        @ScaledMetric(relativeTo: .body) private var line = LumenThreadPaint.line

        public init(
            snapshots: [LumenHemSnapshot?], tint: Color, ink: Color, neutral: Color, selection: Int?, hidden: Bool,
            hover: @escaping (Int?) -> Void, select: @escaping (Int) -> Void
        ) {
            self.snapshots = snapshots
            self.tint = tint
            self.ink = ink
            self.neutral = neutral
            self.selection = selection
            self.hidden = hidden
            self.hover = hover
            self.select = select
        }

        public var body: some View {
            let thread = LumenThreadPaint(
                ink: ink, tint: tint,
                dark: scheme == .dark, plain: contrast == .increased, line: line)
            let mood = LumenHemLight.mood(net: snapshots.last { $0 != nil }??.net)
            let paint = LumenHemPaint(
                thread: thread,
                neutral: scheme == .dark
                    ? thread.bright(thread.arc(mood)) : neutral,
                scale: scale)
            let scene = LumenHemScene(
                snapshots: snapshots, paint: paint, first: 0, selection: hidden ? nil : selection, hidden: hidden)
            let mirrored = direction == .rightToLeft
            GeometryReader { geometry in
                let layout = scene.layout(geometry.size)
                Canvas { context, size in
                    var sheet = context
                    if scene.selection != nil { sheet.opacity = thread.plain ? 0.6 : NativeChartStyle.dimOpacity + 0.1 }
                    scene.resting.draw(.sheet, in: &sheet, size: size)
                    scene.draw(.line, in: &context, size: size)
                }
                .overlay {
                    if let index = scene.selection, snapshots.indices.contains(index), let snapshot = snapshots[index] {
                        Circle().fill(tint)
                            .frame(width: 7, height: 7)
                            .frame(width: 21, height: 21)
                            .glassEffect(.regular, in: .circle)
                            .position(x: layout.place(index), y: layout.level(snapshot.net))
                            .allowsHitTesting(false)
                    }
                }
                .overlay {
                    if !hidden { controls(layout) }
                }
                .scaleEffect(x: mirrored ? -1 : 1)
            }
            .environment(\.layoutDirection, .leftToRight)
        }

        private func controls(_ layout: LumenHemLayout) -> some View {
            let indices = layout.complete.map(\.index)
            return HStack(spacing: 0) {
                ForEach(indices.indices, id: \.self) { offset in
                    let index = indices[offset]
                    let position = layout.place(index)
                    let left = offset == 0 ? 0 : (layout.place(indices[offset - 1]) + position) / 2
                    let right =
                        offset + 1 == indices.count ? layout.width : (layout.place(indices[offset + 1]) + position) / 2
                    Button {
                        select(index)
                    } label: {
                        Color.clear.frame(width: max(right - left, 0)).contentShape(.rect)
                    }.buttonStyle(.plain)
                        .onHover { inside in hover(inside ? index : nil) }
                }
            }
        }
    }
#endif
