#if os(iOS)
    import SwiftUI
    import VeyrandiPresentation

    enum LumenRowPlace: Hashable, Sendable {
        case only, first, middle, last

        init(index: Int, count: Int) {
            self =
                switch (index == 0, index == count - 1) {
                case (true, true): .only
                case (true, false): .first
                case (false, true): .last
                case (false, false): .middle
                }
        }

        var joinsAbove: Bool { self == .middle || self == .last }
        var joinsBelow: Bool { self == .middle || self == .first }
    }

    extension EnvironmentValues {
        @Entry var lumenQuietRowEdge = false
    }

    private struct LumenRowSurface: View {
        let place: LumenRowPlace
        let radius: CGFloat
        @Environment(\.colorScheme) private var colorScheme
        @Environment(\.colorSchemeContrast) private var contrast
        @Environment(\.lumenQuietRowEdge) private var quiet

        private static let overlap: CGFloat = 48

        var body: some View {
            let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
            let light = colorScheme == .light
            ZStack {
                shape.fill(Lumen.card)
                if contrast == .increased {
                    shape.strokeBorder(Color.primary.opacity(0.3), lineWidth: 1.5)
                } else {
                    let top = Color.primary.opacity(place.joinsAbove ? 0.05 : (light ? (quiet ? 0.05 : 0.10) : 0.20))
                    shape.strokeBorder(
                        LinearGradient(
                            colors: [top, Color.primary.opacity(0.05)], startPoint: .top, endPoint: .bottom),
                        lineWidth: 1)
                }
            }
            .padding(.top, place.joinsAbove ? -Self.overlap : 0)
            .padding(.bottom, place.joinsBelow ? -Self.overlap : 0)
            .clipped()
        }
    }

    private struct LumenListRowsModifier: ViewModifier {
        var active: Bool
        var separate: Bool

        func body(content: Content) -> some View {
            if active {
                rows(content).labeledContentStyle(LumenLabeledContentStyle()).datePickerStyle(LumenDatePickerStyle())
            } else {
                content
            }
        }

        @ViewBuilder private func rows(_ content: Content) -> some View {
            if separate {
                content.lumenListRow(.only, separate: true)
            } else {
                ForEach(sections: content) { section in
                    let rebuilt = Section {
                        let rows = Self.placed(section.content)
                        ForEach(rows, id: \.identity) { row in
                            if let place = row.place { row.view.lumenListRow(place) } else { row.view }
                        }
                    } header: {
                        section.header.foregroundStyle(Lumen.secondaryInk)
                    } footer: {
                        section.footer.foregroundStyle(Lumen.secondaryInk)
                    }
                    if let target = section.containerValues.lumenSectionID {
                        rebuilt.id(target)
                    } else {
                        rebuilt
                    }
                }
            }
        }
    }

    private struct LumenLabeledContentStyle: LabeledContentStyle {
        func makeBody(configuration: Configuration) -> some View {
            LabeledContent {
                configuration.content.foregroundStyle(Lumen.secondaryInk)
            } label: {
                configuration.label
            }
            .labeledContentStyle(.automatic)
        }
    }

    private struct LumenDatePickerStyle: DatePickerStyle {
        func makeBody(configuration: Configuration) -> some View {
            LumenDatePickerBody(configuration: configuration)
        }
    }

    private struct LumenDatePickerBody: View {
        let configuration: DatePickerStyleConfiguration
        @Environment(\.dynamicTypeSize) private var textSize

        var body: some View {
            DatePicker(
                selection: configuration.$selection,
                in: (configuration.minimumDate ?? .distantPast)...(configuration.maximumDate ?? .distantFuture),
                displayedComponents: configuration.displayedComponents
            ) {
                configuration.label.dynamicTypeSize(textSize)
            }
            .datePickerStyle(.automatic)
            .dynamicTypeSize(...DynamicTypeSize.accessibility3)
        }
    }

    private struct LumenFocusRevealModifier<Value: Hashable>: ViewModifier {
        let focus: Value?
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @State private var pending = false
        @State private var bottomInset: CGFloat = 0

        func body(content: Content) -> some View {
            ScrollViewReader { proxy in
                content
                    .onChange(of: focus) { previous, _ in
                        pending = focus != nil
                        if previous != nil { reveal(in: proxy) }
                    }
                    .onChange(of: bottomInset) { reveal(in: proxy) }
                    .onScrollGeometryChange(for: CGFloat.self) {
                        $0.contentInsets.bottom
                    } action: { _, inset in
                        bottomInset = inset
                    }
                    .onScrollPhaseChange { _, phase in
                        if phase == .interacting { pending = false }
                    }
            }
        }

        private func reveal(in proxy: ScrollViewProxy) {
            guard pending, let focus else { return }
            withAnimation(reduceMotion ? nil : Motion.settle()) { proxy.scrollTo(focus, anchor: .top) }
        }
    }

    private struct LumenPlacedRow {
        struct Key: Hashable {
            let id: Subview.ID
            let repeated: Int
        }

        let key: Key
        let view: Subview
        let place: LumenRowPlace?

        var identity: AnyHashable { view.containerValues.lumenRowID ?? AnyHashable(key) }
    }

    extension LumenListRowsModifier {
        fileprivate static func placed(_ rows: SubviewsCollection) -> [LumenPlacedRow] {
            let count = rows.count(where: { !$0.containerValues.lumenOpenRow })
            var seen: [Subview.ID: Int] = [:]
            var index = 0
            return rows.map { row in
                let repeated = seen[row.id, default: 0]
                seen[row.id] = repeated + 1
                let open = row.containerValues.lumenOpenRow
                defer { if !open { index += 1 } }
                return LumenPlacedRow(
                    key: .init(id: row.id, repeated: repeated), view: row,
                    place: open ? nil : .init(index: index, count: count))
            }
        }
    }

    extension ContainerValues {
        @Entry fileprivate var lumenOpenRow = false
        @Entry fileprivate var lumenSectionID: AnyHashable?
        @Entry fileprivate var lumenRowID: AnyHashable?
    }

    private struct LumenSwipeRowModifier<Leading: View, Trailing: View>: ViewModifier {
        let place: LumenRowPlace?
        let separate: Bool
        let leading: Leading
        let trailing: Trailing
        @State private var leadingShown = false
        @State private var trailingShown = false

        func body(content: Content) -> some View {
            content.lumenListRow(place, separate: separate || leadingShown || trailingShown)
                .swipeActions(edge: .trailing) {
                    trailing
                } onPresentationChanged: {
                    trailingShown = $0
                }
                .swipeActions(edge: .leading) {
                    leading
                } onPresentationChanged: {
                    leadingShown = $0
                }
        }
    }

    struct LumenForm<Content: View>: View {
        @ViewBuilder let content: Content

        var body: some View {
            Form { content.lumenListRows() }.lumenPage()
        }
    }

    struct LumenList<Content: View>: View {
        @ViewBuilder let content: Content

        var body: some View {
            List { content.lumenListRows() }.lumenPage()
        }
    }

    extension View {
        func lumenSwipeRow(
            _ place: LumenRowPlace?, separate: Bool = false, @ViewBuilder leading: () -> some View,
            @ViewBuilder trailing: () -> some View
        ) -> some View {
            modifier(
                LumenSwipeRowModifier(place: place, separate: separate, leading: leading(), trailing: trailing()))
        }

        func lumenRevealsFocus<Value: Hashable>(_ focus: Value?) -> some View {
            modifier(LumenFocusRevealModifier(focus: focus))
        }

        func lumenListRows(_ active: Bool = true, separate: Bool = false) -> some View {
            modifier(LumenListRowsModifier(active: active, separate: separate))
        }

        func lumenListRow(_ place: LumenRowPlace?, separate: Bool = false) -> some View {
            listRowBackground(
                place.map {
                    LumenRowSurface(
                        place: separate ? .only : $0, radius: separate ? Lumen.rowRadius : Lumen.cardRadius)
                })
        }

        func lumenOpenRows() -> some View {
            listRowBackground(Color.clear).listRowSeparator(.hidden).containerValue(\.lumenOpenRow, true)
        }

        func lumenRowID(_ id: some Hashable) -> some View {
            self.id(id).containerValue(\.lumenRowID, AnyHashable(id))
        }

        func lumenSectionID(_ id: some Hashable) -> some View {
            self.id(id).containerValue(\.lumenSectionID, AnyHashable(id))
        }
    }
#endif
