#if os(iOS)
    import SwiftUI

    /// One part of a Lumen share strip: a key for the selection, the share of the whole as a geometry hint, and
    /// the color of the part.
    struct LumenStripPart<Key: Hashable>: Hashable {
        let key: Key
        /// The share of the whole, from 0 to 1. It sets the width only; the text comes from the exact value.
        let fraction: Double
        let color: Color
    }

    /// A gapped share strip of rounded segments in rank order, with round ends on the whole strip
    /// (DESIGN.md section 5). A tap selects a segment and a second tap clears it; a long press then a drag scrubs
    /// across the segments with the selection haptic. The selected segment keeps its full strength and the others
    /// become fainter. The strip sweeps in from the leading edge when the owner changes `sweep`, and its segments
    /// re-flow when the parts change. Reduce Motion crossfades. The strip is hidden from VoiceOver: the rows of the
    /// owner are its equivalent.
    struct LumenCategoryStrip<Key: Hashable, Label: View>: View {
        let parts: [LumenStripPart<Key>]
        @Binding var selection: Key?
        /// The owner changes this value once to play the entrance sweep. At rest the strip is complete, so a static
        /// render shows the full strip.
        var sweep = 0
        /// The text inside the leading segment, for its width. The owner returns an empty view when no text fits.
        @ViewBuilder var leadingLabel: (CGFloat) -> Label

        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @Environment(\.colorScheme) private var scheme
        @Environment(\.nativePalette) private var palette
        @ScaledMetric(relativeTo: .caption) private var scaledHeight: CGFloat = 28
        /// The segment that the person last chose on the strip. Only a choice on the strip plays the haptic.
        @State private var chosen: Key?

        static var gap: CGFloat { 3 }

        /// The width of each segment: the strip width less the gaps, divided by the shares.
        static func widths(_ fractions: [Double], in width: CGFloat) -> [CGFloat] {
            let available = max(0, width - gap * CGFloat(max(0, fractions.count - 1)))
            return fractions.map { max(0, available * CGFloat($0.isFinite ? $0 : 0)) }
        }

        /// The index of the segment under `offset`. A point in a gap belongs to the nearer segment.
        static func index(at offset: CGFloat, widths: [CGFloat]) -> Int? {
            guard !widths.isEmpty else { return nil }
            var leading: CGFloat = 0
            for (index, width) in widths.enumerated() {
                if offset < leading + width + gap / 2 { return index }
                leading += width + gap
            }
            return widths.count - 1
        }

        private var height: CGFloat { min(scaledHeight, 44) }

        var body: some View {
            GeometryReader { geometry in
                let widths = Self.widths(parts.map(\.fraction), in: geometry.size.width)
                ZStack(alignment: .leading) {
                    Capsule().fill(track)
                    segments(widths)
                        .id(reduceMotion ? parts.map(\.key) : [])
                        .transition(.opacity)
                }
                .clipShape(Capsule())
                .keyframeAnimator(initialValue: 1.0, trigger: sweep) { content, reveal in
                    content.mask(alignment: .leading) {
                        Rectangle().frame(width: geometry.size.width * reveal)
                    }
                } keyframes: { _ in
                    MoveKeyframe(0)
                    CubicKeyframe(1, duration: Motion.seconds(Motion.long))
                }
                .contentShape(.rect)
                .gesture(selectGesture(widths))
            }
            .frame(height: height)
            .animation(reduceMotion ? Motion.fade : Motion.settle(), value: parts)
            .animation(Motion.settle(Motion.short), value: selection)
            .nativeScrubHaptic(chosen)
            .accessibilityHidden(true)
        }

        private var track: Color {
            OverviewColors(palette: palette).ink.opacity(NativeChartStyle.trackOpacity(scheme))
        }

        private func segments(_ widths: [CGFloat]) -> some View {
            HStack(spacing: Self.gap) {
                ForEach(Array(parts.enumerated()), id: \.element.key) { index, part in
                    let width = widths[index]
                    RoundedRectangle(cornerRadius: min(6, width / 2), style: .continuous)
                        .fill(part.color)
                        .opacity(selection == nil || selection == part.key ? 1 : 0.3)
                        .frame(width: width)
                        .overlay(alignment: .leading) {
                            if index == 0, selection == nil { leadingLabel(width) }
                        }
                }
            }
        }

        private func choose(_ key: Key?) {
            chosen = key
            guard selection != key else { return }
            selection = key
        }

        /// A tap selects the segment, and a second tap on it clears the selection. A long press then a drag scrubs,
        /// so a swipe over the strip still scrolls the page.
        private func selectGesture(_ widths: [CGFloat]) -> some Gesture {
            SpatialTapGesture()
                .onEnded { value in
                    guard let index = Self.index(at: value.location.x, widths: widths) else { return }
                    let key = parts[index].key
                    choose(selection == key ? nil : key)
                }
                .exclusively(
                    before: LongPressGesture(minimumDuration: 0.25)
                        .sequenced(before: DragGesture(minimumDistance: 0))
                        .onChanged { value in
                            guard case .second(true, let drag?) = value,
                                let index = Self.index(at: drag.location.x, widths: widths),
                                parts[index].key != chosen
                            else { return }
                            choose(parts[index].key)
                        }
                )
        }
    }

    /// A thin proportional bar under a row name. It grows in from the leading edge after `delay` when the owner
    /// changes `sweep`. At rest it shows its full width, and Reduce Motion never grows it.
    struct LumenCategoryBar: View {
        let fraction: Double
        let color: Color
        var delay: Double = 0
        var sweep = 0
        @Environment(\.colorScheme) private var scheme
        @Environment(\.nativePalette) private var palette
        @Environment(\.accessibilityReduceMotion) private var reduceMotion

        var body: some View {
            GeometryReader { geometry in
                let width = geometry.size.width * CGFloat(min(1, max(0, fraction.isFinite ? fraction : 0)))
                ZStack(alignment: .leading) {
                    Capsule().fill(OverviewColors(palette: palette).ink.opacity(NativeChartStyle.trackOpacity(scheme)))
                    Capsule().fill(color)
                        .frame(width: width > 0 ? max(width, 4) : 0)
                        .keyframeAnimator(initialValue: 1.0, trigger: sweep) { content, scale in
                            content.scaleEffect(x: scale, anchor: .leading)
                        } keyframes: { _ in
                            MoveKeyframe(0)
                            // The hold keeps a duration above zero for the first row too.
                            LinearKeyframe(0, duration: Motion.seconds(Motion.fast) + delay)
                            CubicKeyframe(1, duration: Motion.seconds(Motion.long))
                        }
                }
            }
            .frame(height: 4)
            .animation(reduceMotion ? Motion.fade : Motion.settle(), value: fraction)
            .accessibilityHidden(true)
        }
    }
#endif
