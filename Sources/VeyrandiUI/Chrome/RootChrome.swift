#if os(iOS)
    public import SwiftUI
    import UIKit

    /// The period row of a root plus optional app content, owned below each root's environment boundary. The header
    /// reports its frame, so the chrome knows when the top of the root is out of view.
    struct NativeRootHeader: View {
        enum Placement { case list, scroll }
        var placement: Placement = .list
        var isSearchPresented = false
        /// The period row of Overview, Transactions, or Analytics. Capital and Planning have none.
        var period: AnyView?
        @Environment(\.nativeRootHeader) private var rootHeader
        @Environment(\.nativeRootTitleEdge) private var titleEdge
        /// The leading edge of the header in the scene.
        @State private var leadingEdge: CGFloat?

        var body: some View {
            Group {
                if !isSearchPresented, let period {
                    if placement == .list {
                        Section {
                            EmptyView()
                        } header: {
                            measured(period).listRowInsets(EdgeInsets())
                        }
                        // The header is not a section of content. With this spacing the content starts as far
                        // below the row as on Overview.
                        .listSectionSpacing(.custom(12))
                    } else {
                        measured(period)
                    }
                }
                // The header sits on the open page: a list gives it no row surface (DESIGN.md section 9).
                if let rootHeader { rootHeader.listRowBackground(Color.clear) }
            }
        }

        /// The period row with its frame for the chrome. A list can start its content after the edge of the large
        /// title, as on an iPad; the row of a list then starts before the list content, on the title edge.
        private func measured(_ period: AnyView) -> some View {
            period
                .padding(.leading, placement == .list ? min(shift, 0) : 0)
                .frame(maxWidth: .infinity, alignment: .leading)
                .onGeometryChange(for: CGFloat.self) { proxy in
                    proxy.frame(in: .global).minX
                } action: { edge in
                    leadingEdge = edge
                }
                .background {
                    GeometryReader { proxy in
                        Color.clear.preference(
                            key: NativeRootHeaderGeometry.self,
                            value: .init(frames: [proxy.frame(in: .global)]))
                    }
                    .allowsHitTesting(false)
                }
                .textCase(nil)
        }

        /// The distance from the header to the title edge: negative when the header starts after the title.
        private var shift: CGFloat {
            guard let titleEdge, let leadingEdge else { return 0 }
            return titleEdge - leadingEdge
        }
    }

    /// The system large title, the root toolbar, and the aurora behind the page. Scroll content owns the period row.
    struct RootChrome: ViewModifier {
        let destination: RootDestination
        let isSearchPresented: Binding<Bool>
        var mood: LumenMood = .neutral
        @Environment(\.horizontalSizeClass) private var horizontalSizeClass
        @Environment(\.dynamicTypeSize) private var textSize
        @Environment(\.dismissSearch) private var dismissSearch
        @State private var isHeaderVisible = true
        @State private var periodName: String?
        /// The content is past the height of the large title.
        @State private var isPastTitle = false
        @State private var inlineTitleWidth: CGFloat = 0
        @State private var barWidth: CGFloat = 0
        @State private var itemWidths = RootBarItemWidths()

        func body(content: Content) -> some View {
            content
                .modifier(RootTopGeometry(isRegularWidth: horizontalSizeClass == .regular, isPastTitle: $isPastTitle))
                .modifier(LumenRootBackdrop(mood: mood))
                .transformAnchorPreference(key: NativeRootHeaderGeometry.self, value: .bounds) { value, anchor in
                    value.viewport = anchor
                }
                .backgroundPreferenceValue(NativeRootHeaderGeometry.self) { geometry in
                    GeometryReader { proxy in
                        Color.clear.preference(
                            key: NativeRootHeaderVisibility.self,
                            value: headerIsVisible(geometry, in: proxy))
                    }
                    .allowsHitTesting(false)
                }
                // A lazy list removes the row when it scrolls out, so the last name stays for the subtitle. An empty
                // name comes from a root that shows no row: the bar then shows no period.
                .onPreferenceChange(NativeRootPeriodName.self) { name in
                    if let name { periodName = name.isEmpty ? nil : name }
                }
                .onPreferenceChange(NativeRootHeaderVisibility.self) { visible in
                    if isHeaderVisible != visible { isHeaderVisible = visible }
                }
                .safeAreaInset(edge: .bottom, spacing: 0) { NativeRootAccessBanner() }
                .background { inlineTitleMeasure }
                // The bar puts its items in the safe area, as the root puts its content.
                .onGeometryChange(for: CGFloat.self, of: \.size.width) { width in
                    barWidth = width
                }
                .onChange(of: textSize) { _, _ in measureAddAgain() }
                .onChange(of: horizontalSizeClass) { _, _ in measureAddAgain() }
                .navigationTitle(Text.shell(LocalizedStringKey(destination.titleKey)))
                .navigationSubtitle(Text(verbatim: collapsedPeriod ?? ""))
                .toolbarTitleDisplayMode(
                    destination == .transactions && isSearchPresented.wrappedValue && horizontalSizeClass == .regular
                        ? .inline : .large
                )
                .toolbar { toolbar }
        }

        private var headerShown: Bool { periodName == nil ? !isPastTitle : isHeaderVisible }

        private func measureAddAgain() {
            let showsWord = headerShown || itemWidths.wordFits(titleWidth: inlineTitleWidth, barWidth: barWidth)
            if !showsWord { itemWidths.addWord = nil }
        }

        private var collapsedPeriod: String? {
            let searching = destination == .transactions && isSearchPresented.wrappedValue
            return headerShown || searching ? nil : periodName
        }

        @ToolbarContentBuilder private var toolbar: some ToolbarContent {
            if destination == .transactions && isSearchPresented.wrappedValue {
                if horizontalSizeClass == .regular && UIDevice.current.userInterfaceIdiom == .pad {
                    ToolbarItem(placement: .cancellationAction) {
                        Button(role: .close) {
                            dismissSearch()
                            isSearchPresented.wrappedValue = false
                        }
                        .accessibilityIdentifier("shell.search.close")
                    }
                }
            } else {
                RootToolbar(
                    destination: destination,
                    isSearchPresented: isSearchPresented,
                    isRegularWidth: horizontalSizeClass == .regular,
                    // A root with a period row measures the row; another root reads its scroll position.
                    isHeaderVisible: headerShown,
                    titleWidth: inlineTitleWidth,
                    barWidth: barWidth,
                    itemWidths: $itemWidths
                )
            }
        }

        private var inlineTitleMeasure: some View {
            VStack {
                Text.shell(LocalizedStringKey(destination.titleKey))
                    .font(.headline)
                if let periodName { Text(verbatim: periodName).font(.subheadline) }
            }
            .dynamicTypeSize(...DynamicTypeSize.xxLarge)
            .fixedSize()
            .hidden()
            .onGeometryChange(for: CGFloat.self) { proxy in
                proxy.size.width
            } action: { width in
                inlineTitleWidth = width
            }
        }

        private func headerIsVisible(_ geometry: NativeRootHeaderGeometry.Value, in proxy: GeometryProxy) -> Bool {
            guard !geometry.frames.isEmpty else { return false }
            guard let anchor = geometry.viewport else { return true }
            let origin = proxy.frame(in: .global).origin
            let viewport = proxy[anchor].offsetBy(dx: origin.x, dy: origin.y)
            guard validBounds(viewport) else { return true }
            return geometry.frames.contains { frame in
                guard validBounds(frame) else { return true }
                let intersection = frame.intersection(viewport)
                return !intersection.isNull && intersection.width > 0 && intersection.height > 0
            }
        }

        private func validBounds(_ bounds: CGRect) -> Bool {
            bounds.minX.isFinite && bounds.minY.isFinite && bounds.width.isFinite && bounds.height.isFinite
                && bounds.width > 0 && bounds.height > 0
        }
    }

    /// The two measurements of the top of a root that the scroll content cannot give: the edge of the large title
    /// and the scroll position.
    private struct RootTopGeometry: ViewModifier {
        let isRegularWidth: Bool
        @Binding var isPastTitle: Bool
        /// The leading edge of the large title in the scene.
        @State private var titleEdge: CGFloat?
        /// The geometry closure is not on the main actor, so it cannot read the device idiom itself.
        private let isPad = UIDevice.current.userInterfaceIdiom == .pad

        func body(content: Content) -> some View {
            content
                .environment(\.nativeRootTitleEdge, titleEdge)
                // The system large title starts 16 points after the leading edge in a compact width and 20 in a
                // regular one. An iPad reports the inset of its readable content as a safe area, and its title
                // starts before that inset.
                .onGeometryChange(for: CGFloat.self) { proxy in
                    proxy.frame(in: .global).minX
                        - (isPad ? proxy.safeAreaInsets.leading : 0)
                } action: { edge in
                    titleEdge = edge + (isRegularWidth ? 20 : 16)
                }
                // A root with no period row has no header to measure: its top is in view until the content moves
                // by the height of the inline bar.
                .onScrollGeometryChange(for: Bool.self) { geometry in
                    geometry.contentOffset.y + geometry.contentInsets.top > 44
                } action: { _, past in
                    isPastTitle = past
                }
        }
    }

    /// Global header frames cross native List hosts; only the root resolves an anchor in its own host.
    nonisolated private struct NativeRootHeaderGeometry: PreferenceKey {
        struct Value {
            var frames: [CGRect] = []
            var viewport: Anchor<CGRect>?
        }

        static var defaultValue: Value { Value() }

        static func reduce(value: inout Value, nextValue: () -> Value) {
            let next = nextValue()
            value.frames.append(contentsOf: next.frames)
            if let viewport = next.viewport { value.viewport = viewport }
        }
    }

    nonisolated private struct NativeRootHeaderVisibility: PreferenceKey {
        static let defaultValue = false

        static func reduce(value: inout Bool, nextValue: () -> Bool) {
            value = value || nextValue()
        }
    }

    public extension EnvironmentValues {
        /// Optional app-level first row inside each root's scrollable content.
        @Entry var nativeRootHeader: AnyView?
    }

    extension EnvironmentValues {
        /// The leading edge of the large title of the root in the scene.
        @Entry var nativeRootTitleEdge: CGFloat?
    }

    extension View {
        /// Gives a root the shared chrome of its destination. A root with a search field passes the presentation
        /// state of the field, so that the Search item can present it. `mood` sets the colors of the aurora behind
        /// the page.
        func rootChrome(
            for destination: RootDestination, search: Binding<Bool> = .constant(false), mood: LumenMood = .neutral
        ) -> some View {
            modifier(RootChrome(destination: destination, isSearchPresented: search, mood: mood))
        }
    }
#endif
