#if os(iOS) && DEBUG
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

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
        var texture = LumenLabFanTexture.lines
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
                let shapes = LumenLabFanShapes(layout: layout)
                let colors = groups.map(\.color)
                let still = LumenLabFanPaint(
                    layout: layout, tracks: tracks, shapes: shapes, colors: colors, frame: kit(nil),
                    selection: selection,
                    hidden: hidden, texture: texture)
                ZStack(alignment: .topLeading) {
                    ZStack {
                        Canvas { context, _ in still.drawGlow(in: &context) }
                        Canvas { context, _ in still.drawThreads(in: &context) }
                            .overlay { LumenLabFanBand(width: CGFloat(layout.finish)) }
                            .compositingGroup()
                        LumenLabClock { time in
                            let moving = LumenLabFanPaint(
                                layout: layout, tracks: tracks, shapes: shapes, colors: colors, frame: kit(time),
                                selection: selection, hidden: hidden, texture: texture)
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
