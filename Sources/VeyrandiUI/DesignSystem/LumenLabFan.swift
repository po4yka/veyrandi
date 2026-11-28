#if os(iOS) && DEBUG
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct LumenLabFanTrack: Sendable {
        let points: [CGPoint]
        let lengths: [Double]
        let gate: Double

        init(layout: LumenLabFanLayout, thread: Int) {
            let lead = layout.lead(thread)
            let points = [lead[0]] + layout.fan(thread)
            var lengths = [0.0]
            for index in 1..<points.count {
                let (last, next) = (points[index - 1], points[index])
                lengths.append(lengths[index - 1] + hypot(next.x - last.x, next.y - last.y))
            }
            self.points = points
            self.lengths = lengths
            gate = lead[1].x
        }

        var total: Double { lengths[lengths.count - 1] }

        func place(_ length: Double) -> CGPoint {
            if length <= 0 { return CGPoint(x: length, y: points[0].y) }
            guard length < total, let next = lengths.firstIndex(where: { $0 >= length }), next > 0 else {
                let last = points[points.count - 1]
                return CGPoint(x: last.x + max(length - total, 0), y: last.y)
            }
            let span = lengths[next] - lengths[next - 1]
            let part = span > 0 ? (length - lengths[next - 1]) / span : 0
            let (last, end) = (points[next - 1], points[next])
            return CGPoint(x: last.x + (end.x - last.x) * part, y: last.y + (end.y - last.y) * part)
        }

        func piece(from start: Double, to end: Double) -> Path {
            var path = Path()
            path.move(to: place(start))
            for index in lengths.indices where lengths[index] > start && lengths[index] < end {
                path.addLine(to: points[index])
            }
            path.addLine(to: place(end))
            return path
        }
    }

    struct LumenLabFanPaint: Sendable {
        let layout: LumenLabFanLayout
        let tracks: [LumenLabFanTrack]
        let colors: [Color]
        let frame: LumenLabFrame
        let selection: Int?
        let hidden: Bool

        private var lit: Double { frame.dark ? 0.85 * (1 + LumenLabBand.limit) : 0.85 }
        private var lead: Double { hidden ? LumenLabThread.out : (frame.dark ? 0.8 : 0.5) }

        private func strength(_ group: Int) -> Double {
            selection == nil || selection == group ? 1 : (frame.plain ? 0.45 : 0.3)
        }

        private static func line(_ points: [CGPoint]) -> Path {
            var path = Path()
            path.addLines(points)
            return path
        }

        private func threads(_ group: Int) -> Path {
            var path = Path()
            let first = layout.first(group)
            for thread in first..<first + layout.counts[group] { path.addPath(Self.line(layout.fan(thread))) }
            return path
        }

        private func shading(_ group: Int) -> GraphicsContext.Shading {
            let color = colors[group].opacity(lit * strength(group))
            guard !layout.form.hasPrism else { return .color(color) }
            return .linearGradient(
                Gradient(colors: [frame.ink.opacity(lead), color]), startPoint: CGPoint(x: layout.entry, y: 0),
                endPoint: CGPoint(x: layout.entry + LumenLabFanLayout.zone, y: 0))
        }

        func drawGlow(in context: inout GraphicsContext) {
            guard frame.dark, !frame.plain, !hidden else { return }
            context.addFilter(.blur(radius: 7))
            for group in layout.shown {
                context.stroke(
                    threads(group), with: .color(colors[group].opacity(0.5 * strength(group))),
                    style: StrokeStyle(lineWidth: frame.weight * 2.6, lineCap: .round, lineJoin: .round))
            }
        }

        func drawThreads(in context: inout GraphicsContext) {
            var leads = Path()
            for thread in 0..<LumenLabThread.count { leads.addPath(Self.line(layout.lead(thread))) }
            let fade = Gradient(stops: [
                .init(color: frame.ink.opacity(0), location: 0), .init(color: frame.ink.opacity(lead), location: 0.6),
                .init(color: frame.ink.opacity(lead), location: 1),
            ])
            context.stroke(
                leads, with: .linearGradient(fade, startPoint: .zero, endPoint: CGPoint(x: layout.entry, y: 0)),
                style: StrokeStyle(lineWidth: frame.weight))
            drawWedge(in: &context)
            guard !hidden else { return }
            for group in layout.shown {
                context.stroke(
                    threads(group), with: shading(group), style: StrokeStyle(lineWidth: frame.weight, lineJoin: .round))
                drawHead(group, in: &context)
            }
            drawFringe(in: &context)
        }

        private func drawHead(_ group: Int, in context: inout GraphicsContext) {
            let side = LumenLabFanLayout.head
            let span = Double(layout.counts[group] - 1) * LumenLabFanLayout.pitch + side
            let head = Path(
                roundedRect: CGRect(
                    x: layout.finish - side, y: layout.target(group) - span / 2, width: side, height: span),
                cornerRadius: side / 2)
            let color = colors[group].opacity(strength(group))
            if frame.dark, !frame.plain, strength(group) == 1 {
                var glow = context
                glow.addFilter(.shadow(color: colors[group].opacity(0.7), radius: side))
                glow.fill(head, with: .color(color))
            } else {
                context.fill(head, with: .color(color))
            }
        }

        private func drawWedge(in context: inout GraphicsContext) {
            guard layout.form.hasPrism else { return }
            var wedge = Path()
            wedge.move(to: CGPoint(x: layout.entry, y: layout.top))
            wedge.addLine(to: CGPoint(x: layout.entry, y: layout.bottom))
            wedge.addLine(to: CGPoint(x: layout.entry + LumenLabFanLayout.depth, y: layout.bottom))
            wedge.closeSubpath()
            context.fill(wedge, with: .color(frame.ink.opacity(frame.dark ? 0.16 : 0.1)))
            guard frame.plain else { return }
            frame.hairline(wedge, in: &context)
        }

        private func drawFringe(in context: inout GraphicsContext) {
            guard layout.form.hasPrism else { return }
            for group in layout.shown {
                let first = layout.first(group)
                let start = layout.level(first) - LumenLabFanLayout.pitch / 2
                let end = layout.level(first + layout.counts[group] - 1) + LumenLabFanLayout.pitch / 2
                let face = Self.line([
                    CGPoint(x: layout.face(start), y: start), CGPoint(x: layout.face(end), y: end),
                ])
                context.stroke(face, with: .color(colors[group].opacity(strength(group))), lineWidth: 2)
            }
            guard !frame.plain else { return }
            let rim = Self.line([
                CGPoint(x: layout.entry, y: layout.top), CGPoint(x: layout.entry, y: layout.bottom),
            ])
            context.stroke(rim, with: .color(.white.opacity(frame.dark ? 0.5 : 0.9)), lineWidth: 1)
        }

        func drawRuns(in context: inout GraphicsContext) {
            guard !hidden else { return }
            for (thread, track) in tracks.enumerated() {
                let group = layout.group(of: thread)
                guard strength(group) == 1,
                    let turn = frame.turn(seed: LumenLabFrame.seed(thread), speed: 1)
                else { continue }
                let front = (turn * 1.3 - 0.1) * track.total
                let tail = front - 0.22 * track.total
                let start = max(tail, frame.dark ? 0 : track.gate)
                let end = min(front, track.total)
                guard end - start > 3 else { continue }
                let rise = min(max(turn / 0.14, 0), 1)
                let span = (track.place(tail).x, track.place(front).x)
                if start < track.gate {
                    drawRun(
                        track.piece(from: start, to: min(end, track.gate)), .white.opacity(0.6 * rise), span,
                        in: &context)
                }
                if end > track.gate {
                    let shade =
                        frame.dark
                        ? colors[group].mix(with: .white, by: 0.55).opacity(0.9 * rise) : colors[group].opacity(rise)
                    drawRun(track.piece(from: max(start, track.gate), to: end), shade, span, in: &context)
                }
            }
        }

        private func drawRun(
            _ path: Path, _ shade: Color, _ span: (CGFloat, CGFloat), in context: inout GraphicsContext
        ) {
            let light = Gradient(stops: [
                .init(color: shade.opacity(0), location: 0), .init(color: shade, location: 0.8),
                .init(color: shade.opacity(0), location: 1),
            ])
            context.stroke(
                path,
                with: .linearGradient(
                    light, startPoint: CGPoint(x: span.0, y: 0), endPoint: CGPoint(x: span.1, y: 0)),
                style: StrokeStyle(lineWidth: frame.weight + 0.8, lineCap: .butt, lineJoin: .round))
        }
    }

    private struct LumenLabFanBand: View {
        let width: CGFloat
        @Environment(\.lumenLabTilt) private var tilt
        @Environment(\.lumenLabBandWidth) private var bandWidth
        @Environment(\.colorScheme) private var scheme
        @Environment(\.colorSchemeContrast) private var contrast
        @Environment(\.accessibilityReduceMotion) private var reduceMotion

        var body: some View {
            let dark = scheme == .dark
            let limit = LumenLabBand.limit
            let moves = tilt != nil && contrast != .increased && !reduceMotion
            let stops = (0...32).map { step -> Gradient.Stop in
                let place = Double(step) / 32
                let gain = moves ? LumenLabBand.gain(at: place, tilt: tilt ?? 0, width: bandWidth) : 0
                return .init(
                    color: .black.opacity(dark ? limit * (1 - gain) / (1 + limit) : limit * gain), location: place)
            }
            HStack(spacing: 0) {
                LinearGradient(stops: stops, startPoint: .leading, endPoint: .trailing).frame(width: width)
                Color.black.opacity(dark ? limit / (1 + limit) : 0)
            }
            .blendMode(.destinationOut)
            .allowsHitTesting(false)
        }
    }

    struct LumenLabFanMark: View {
        let groups: [LumenLabSpectrumGroup]
        let form: LumenLabFanForm
        var hidden = false
        @Binding var selection: Int?
        @Environment(\.colorScheme) private var colorScheme
        @Environment(\.colorSchemeContrast) private var contrast
        @Environment(\.layoutDirection) private var direction
        @Environment(\.locale) private var locale
        @Environment(\.nativePalette) private var palette
        @ScaledMetric(relativeTo: .body) private var line: CGFloat = 1.4
        @ScaledMetric(relativeTo: .subheadline) private var row: CGFloat = 44
        @ScaledMetric(relativeTo: .caption) private var slim: CGFloat = 24

        private var counts: [Int] {
            hidden ? LumenLabFanShares.hidden(groups: groups.count) : LumenLabFanShares.threads(groups.map(\.amount))
        }

        private func layout(_ width: CGFloat) -> LumenLabFanLayout {
            LumenLabFanLayout(counts: counts, width: width, form: form, row: form == .wide ? slim : row)
        }

        private func kit(_ time: Double?) -> LumenLabFrame {
            let colors = OverviewColors(palette: palette)
            return LumenLabFrame(
                ink: colors.ink, neutral: colors.neutral, tint: Lumen.tint(palette), positive: Lumen.income,
                negative: Lumen.overspend, dark: colorScheme == .dark, plain: contrast == .increased, line: line,
                time: time, tilt: nil)
        }

        var body: some View {
            GeometryReader { proxy in
                let layout = layout(proxy.size.width)
                let tracks = (0..<LumenLabThread.count).map { LumenLabFanTrack(layout: layout, thread: $0) }
                let colors = groups.map(\.color)
                let still = LumenLabFanPaint(
                    layout: layout, tracks: tracks, colors: colors, frame: kit(nil), selection: selection,
                    hidden: hidden)
                ZStack(alignment: .topLeading) {
                    ZStack {
                        Canvas { context, _ in still.drawGlow(in: &context) }
                        Canvas { context, _ in still.drawThreads(in: &context) }
                            .overlay { LumenLabFanBand(width: CGFloat(layout.finish)) }
                            .compositingGroup()
                        LumenLabClock { time in
                            let moving = LumenLabFanPaint(
                                layout: layout, tracks: tracks, colors: colors, frame: kit(time),
                                selection: selection, hidden: hidden)
                            Canvas(rendersAsynchronously: true) { @Sendable context, _ in
                                moving.drawRuns(in: &context)
                            }
                        }
                    }
                    .environment(\.layoutDirection, .leftToRight)
                    .scaleEffect(x: direction == .rightToLeft ? -1 : 1)
                    .accessibilityHidden(true)
                    .contentShape(.rect)
                    .gesture(
                        SpatialTapGesture().onEnded { value in
                            let place =
                                direction == .rightToLeft ? proxy.size.width - value.location.x : value.location.x
                            guard !hidden, let group = layout.group(at: CGPoint(x: place, y: value.location.y))
                            else { return }
                            selection = selection == group ? nil : group
                        }
                    )
                    rows(layout)
                }
                .simultaneousGesture(scrub(layout))
            }
            .frame(height: CGFloat(layout(0).height))
            .nativeScrubHaptic(selection)
        }

        private func scrub(_ layout: LumenLabFanLayout) -> some Gesture {
            LongPressGesture(minimumDuration: 0.25)
                .sequenced(before: DragGesture(minimumDistance: 0))
                .onChanged { value in
                    guard !hidden, case .second(true, let drag?) = value,
                        let group = layout.shown.first(where: { layout.band($0).contains(drag.location.y) }),
                        group != selection
                    else { return }
                    selection = group
                }
        }

        private func rows(_ layout: LumenLabFanLayout) -> some View {
            let heights = layout.heights
            let percents = LumenLabFanShares.whole(groups.map(\.amount), into: 100)
            return VStack(alignment: .leading, spacing: 0) {
                ForEach(layout.shown, id: \.self) { group in
                    Button {
                        selection = selection == group ? nil : group
                    } label: {
                        label(group, percent: percents[group])
                            .frame(width: CGFloat(layout.text), height: CGFloat(heights[group]), alignment: .leading)
                            .contentShape(.rect)
                    }
                    .buttonStyle(.plain)
                    .disabled(hidden)
                }
            }
            .padding(.leading, CGFloat(layout.finish + 8))
            .padding(.top, CGFloat((layout.height - heights.reduce(0, +)) / 2))
        }

        @ViewBuilder private func label(_ group: Int, percent: Int) -> some View {
            let chosen = selection == group
            let faded = selection != nil && !chosen
            if hidden {
                Capsule().fill(Lumen.secondaryInk.opacity(0.3)).frame(width: 64, height: 6)
            } else if form == .wide {
                Text(verbatim: "\(groups[group].name)  \(percent) %")
                    .font(.caption.weight(chosen ? .semibold : .regular)).monospacedDigit().lineLimit(1)
                    .opacity(faded ? 0.4 : 1)
            } else {
                let amount = LumenLabText.money(groups[group].amount).map { Localizer(locale: locale).money($0) } ?? ""
                HStack(spacing: 4) {
                    VStack(alignment: .leading, spacing: 0) {
                        Text(verbatim: groups[group].name)
                            .font(.subheadline.weight(chosen ? .semibold : .regular)).lineLimit(1)
                        Text(verbatim: "\(amount) · \(percent) %")
                            .font(.footnote).monospacedDigit().foregroundStyle(Lumen.secondaryInk).lineLimit(1)
                    }
                    Spacer(minLength: 0)
                    if chosen {
                        Image(systemName: "chevron.forward")
                            .font(.footnote.weight(.semibold)).foregroundStyle(Lumen.secondaryInk)
                    }
                }
                .opacity(faded ? 0.4 : 1)
            }
        }
    }
#endif
