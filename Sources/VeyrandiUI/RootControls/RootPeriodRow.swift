#if os(iOS)
    import SwiftUI
    import VeyrandiPresentation

    struct RootPeriodItem: Identifiable, Equatable {
        let id: Int
        let name: String
        var caption: String?
        var captionPending = false
        var selectedCaption: String?
        var spokenLabel: String?
    }

    struct RootPeriodRow<Choices: View>: View {
        let identifier: String
        let items: [RootPeriodItem]
        let selection: Int
        let select: (Int) -> Void
        let label: Text
        let value: String
        let subtitle: String
        @ViewBuilder let choices: () -> Choices
        @Environment(\.locale) private var locale
        @Environment(\.dynamicTypeSize) private var textSize
        @Environment(\.nativeRootPeriodInset) private var inset
        @State private var position = ScrollPosition(idType: Int.self)
        @State private var adjusted: Int?
        @AccessibilityFocusState private var selectedFocused: Bool
        @ScaledMetric(relativeTo: .title2) private var height: CGFloat = 52
        @ScaledMetric(relativeTo: .title2) private var plainHeight: CGFloat = 44
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @Environment(\.colorSchemeContrast) private var contrast

        private var hasCaptions: Bool {
            items.contains { $0.caption != nil || $0.selectedCaption != nil }
        }

        var body: some View {
            if textSize.isAccessibilitySize, let item = items.first(where: { $0.id == selection }) {
                period(item)
                    .padding(.horizontal, inset)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .preference(key: NativeRootPeriodName.self, value: subtitle)
            } else {
                scroll
            }
        }

        private var scroll: some View {
            GeometryReader { proxy in
                ScrollView(.horizontal) {
                    LazyHStack(alignment: .top, spacing: 18) {
                        ForEach(items) { item in
                            period(item)
                                .frame(
                                    minWidth: item.id == items.last?.id ? max(proxy.size.width - 2 * inset, 0) : nil,
                                    alignment: .leading
                                )
                                .id(item.id)
                        }
                    }
                    .scrollTargetLayout()
                }
                .scrollPosition($position, anchor: .leading)
                .scrollTargetBehavior(.viewAligned)
                .scrollIndicators(.hidden)
                .contentMargins(.horizontal, inset, for: .scrollContent)
                .mask {
                    LinearGradient(
                        stops: [.init(color: .black, location: 0.86), .init(color: .clear, location: 1)],
                        startPoint: .leading, endPoint: .trailing)
                }
            }
            .frame(height: hasCaptions ? height : plainHeight)
            .preference(key: NativeRootPeriodName.self, value: subtitle)
            .onAppear { position.scrollTo(id: selection, anchor: .leading) }
            .onScrollPhaseChange { _, phase in
                guard phase == .idle, let stopped = position.viewID(type: Int.self) else { return }
                if stopped != selection { select(stopped) }
            }
            .onChange(of: selection) { _, new in
                if adjusted == new { selectedFocused = true }
                adjusted = nil
                withAnimation(reduceMotion ? nil : Motion.settle()) { position.scrollTo(id: new, anchor: .leading) }
            }
        }

        @ViewBuilder private func period(_ item: RootPeriodItem) -> some View {
            if item.id == selection {
                Menu {
                    choices()
                } label: {
                    if textSize.isAccessibilitySize {
                        HStack(alignment: .firstTextBaseline) {
                            Text(verbatim: value).font(Font.allo(.body, weight: .medium))
                                .multilineTextAlignment(.leading).fixedSize(horizontal: false, vertical: true)
                            Image(systemName: "chevron.down").font(Font.allo(.footnote))
                        }
                        .frame(minHeight: 44)
                    } else {
                        sized(item, selected: true)
                    }
                }
                .buttonStyle(.borderless)
                .accessibilityLabel(label)
                .accessibilityValue(Text(verbatim: value))
                .accessibilityAdjustableAction { direction in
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
                    select(item.id)
                } label: {
                    sized(item, selected: false)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(
                    Text(
                        verbatim: item.spokenLabel
                            ?? [item.name, item.caption].compactMap { $0 }.listed(in: locale))
                )
                .accessibilityIdentifier("\(identifier).\(item.id)")
            }
        }

        private func sized(_ item: RootPeriodItem, selected: Bool) -> some View {
            ZStack(alignment: .topLeading) {
                word(item, selected: !selected, captioned: !selected).hidden()
                word(item, selected: selected)
            }
        }

        private func word(_ item: RootPeriodItem, selected: Bool, captioned: Bool = true) -> some View {
            VStack(alignment: .leading, spacing: 1) {
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text(verbatim: item.name)
                        .font(Font.allo(.body, weight: selected ? .medium : .regular))
                        .foregroundStyle(selected ? AnyShapeStyle(Color.primary) : AnyShapeStyle(Lumen.secondaryInk))
                        .opacity(
                            selected || item.id < selection || contrast == .increased
                                ? 1 : max(1 - 0.22 * Double(item.id - selection - 1), 0.3))
                    if selected {
                        Image(systemName: "chevron.down").font(Font.allo(.footnote, weight: .medium))
                            .foregroundStyle(Color.primary)
                    }
                }
                if hasCaptions, captioned {
                    Text(verbatim: (selected ? item.selectedCaption : item.caption) ?? " ")
                        .font(Font.allo(.footnote)).monospacedDigit().foregroundStyle(Lumen.secondaryInk)
                        .redacted(reason: item.captionPending && !selected ? .placeholder : [])
                }
            }
            .lineLimit(1).fixedSize()
            .frame(minHeight: 44, alignment: .topLeading)
            .contentShape(.rect)
        }
    }

    nonisolated struct NativeRootPeriodName: PreferenceKey {
        static let defaultValue: String? = nil

        static func reduce(value: inout String?, nextValue: () -> String?) {
            value = value ?? nextValue()
        }
    }
#endif
