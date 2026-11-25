#if os(iOS)
    import SwiftUI

    /// One period of the root period row. `id` counts from the newest period, which is 0.
    struct RootPeriodItem: Identifiable, Equatable {
        let id: Int
        let name: String
        /// The caption while another period is selected: the year of the last period of a year and the result.
        /// Nil shows the name alone.
        var caption: String?
        /// The caption while this period is selected: its year.
        var selectedCaption: String?
        /// The spoken label while another period is selected. Nil speaks the name and the caption. A month gives
        /// its year here, because the caption has the year for December only.
        var spokenLabel: String?
    }

    /// The period control of Overview, Transactions, and Analytics: a row of period names below the large title.
    ///
    /// The selected period is the first word, on the leading edge of the title, and it is the period menu. The
    /// earlier periods follow it. A drag along the row selects the period that stops at the leading edge, and a tap
    /// on another period selects it. The row is text only: the page light is the one luminous element of a root.
    struct RootPeriodRow<Choices: View>: View {
        /// The identifier of the selected period. The other periods add their `id` to it.
        let identifier: String
        /// The periods inside the data bounds, from the newest to the oldest.
        let items: [RootPeriodItem]
        let selection: Int
        let select: (Int) -> Void
        let label: Text
        /// The spoken value: the selected period and what its caption states.
        let value: String
        /// The selected period for the collapsed navigation bar.
        let subtitle: String
        /// The distance from the leading edge of the row to the leading edge of the large title.
        var inset: CGFloat = 16
        @ViewBuilder let choices: () -> Choices
        @State private var position = ScrollPosition(idType: Int.self)
        /// The period that a VoiceOver adjustment asked for, until the selection changes.
        @State private var adjusted: Int?
        @AccessibilityFocusState private var selectedFocused: Bool
        @ScaledMetric(relativeTo: .title2) private var height: CGFloat = 52
        @ScaledMetric(relativeTo: .title2) private var plainHeight: CGFloat = 44
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @Environment(\.colorSchemeContrast) private var contrast

        /// A row in which no period has a caption has no caption line.
        private var hasCaptions: Bool {
            items.contains { $0.caption != nil || $0.selectedCaption != nil }
        }

        var body: some View {
            GeometryReader { proxy in
                ScrollView(.horizontal) {
                    LazyHStack(alignment: .top, spacing: 18) {
                        ForEach(items) { item in
                            period(item).id(item.id)
                        }
                    }
                    .scrollTargetLayout()
                }
                .scrollPosition($position, anchor: .leading)
                .scrollTargetBehavior(.viewAligned)
                .scrollIndicators(.hidden)
                .contentMargins(.leading, inset, for: .scrollContent)
                // The oldest period can reach the leading edge too.
                .contentMargins(.trailing, max(proxy.size.width - 120, 0), for: .scrollContent)
                .mask {
                    LinearGradient(
                        stops: [.init(color: .black, location: 0.86), .init(color: .clear, location: 1)],
                        startPoint: .leading, endPoint: .trailing)
                }
            }
            .frame(height: hasCaptions ? height : plainHeight)
            .preference(key: NativeRootPeriodName.self, value: subtitle)
            .onAppear { position.scrollTo(id: selection, anchor: .leading) }
            // A drag selects the period when the scroll stops, so the root reads its data one time.
            .onScrollPhaseChange { _, phase in
                guard phase == .idle, let stopped = position.viewID(type: Int.self) else { return }
                if stopped != selection { select(stopped) }
            }
            .onChange(of: selection) { _, new in
                // The selected period is a new view after each change. Without the focus, a second VoiceOver
                // adjustment does nothing.
                // A root can refuse the adjustment; a later change by another input then moves no focus.
                if adjusted == new { selectedFocused = true }
                adjusted = nil
                // The period that a drag selected changes its width, so the row goes to the title edge again.
                withAnimation(reduceMotion ? nil : Motion.settle()) { position.scrollTo(id: new, anchor: .leading) }
            }
        }

        @ViewBuilder private func period(_ item: RootPeriodItem) -> some View {
            if item.id == selection {
                Menu {
                    choices()
                } label: {
                    sized(item, selected: true)
                }
                .buttonStyle(.borderless)
                .accessibilityLabel(label)
                .accessibilityValue(Text(verbatim: value))
                .accessibilityAdjustableAction { direction in
                    // A later period has a smaller id.
                    let next = selection + (direction == .increment ? -1 : 1)
                    if items.contains(where: { $0.id == next }) {
                        adjusted = next
                        select(next)
                    }
                }
                .accessibilityFocused($selectedFocused)
                .accessibilityIdentifier(identifier)
            } else {
                Button {
                    // The change of the selection moves the row.
                    select(item.id)
                } label: {
                    sized(item, selected: false)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(
                    Text(
                        verbatim: item.spokenLabel
                            ?? [item.name, item.caption].compactMap { $0 }.joined(separator: ", "))
                )
                .accessibilityIdentifier("\(identifier).\(item.id)")
            }
        }

        /// A period keeps the width of its two names in both states. A width that changes with the selection moves
        /// the row while it comes to rest, and the selected period then stops off the title edge. The selected
        /// period keeps no room for the caption that it does not show: a long caption, as the result of the month
        /// in progress, then leaves no empty gap after the selected name.
        private func sized(_ item: RootPeriodItem, selected: Bool) -> some View {
            ZStack(alignment: .topLeading) {
                word(item, selected: !selected, captioned: !selected).hidden()
                word(item, selected: selected)
            }
        }

        private func word(_ item: RootPeriodItem, selected: Bool, captioned: Bool = true) -> some View {
            VStack(alignment: .leading, spacing: 1) {
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    // The name of an earlier period is fainter the farther it is from the selected period. A caption
                    // keeps the full secondary ink, and Increase Contrast keeps each name at it too.
                    Text(verbatim: item.name)
                        .font(.title2.weight(selected ? .bold : .regular))
                        .foregroundStyle(selected ? AnyShapeStyle(Color.primary) : AnyShapeStyle(Lumen.secondaryInk))
                        .opacity(
                            selected || item.id < selection || contrast == .increased
                                ? 1 : max(1 - 0.22 * Double(item.id - selection - 1), 0.3))
                    if selected {
                        Image(systemName: "chevron.down").font(.footnote.weight(.semibold))
                            .foregroundStyle(Color.primary)
                    }
                }
                if hasCaptions, captioned {
                    // An empty caption keeps the height of the row.
                    Text(verbatim: (selected ? item.selectedCaption : item.caption) ?? " ")
                        .font(.footnote).monospacedDigit().foregroundStyle(Lumen.secondaryInk)
                }
            }
            .lineLimit(1).fixedSize()
            .frame(minHeight: 44, alignment: .topLeading)
            .contentShape(.rect)
        }
    }

    /// The selected period of the root, for the subtitle of the collapsed navigation bar. An empty name states that
    /// the root shows no period row.
    nonisolated struct NativeRootPeriodName: PreferenceKey {
        static let defaultValue: String? = nil

        static func reduce(value: inout String?, nextValue: () -> String?) {
            value = value ?? nextValue()
        }
    }
#endif
