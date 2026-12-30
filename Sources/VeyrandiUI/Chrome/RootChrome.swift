#if os(iOS)
    public import SwiftUI
    import UIKit
    import VeyrandiPresentation

    struct NativeRootHeader: View {
        enum Placement { case list, scroll }
        var placement: Placement = .list
        var isSearchPresented = false
        var period: AnyView?
        var showsUnitSwitch = false
        @Environment(ShellState.self) private var shell: ShellState?
        @Environment(\.nativeRootTitleEdge) private var titleEdge
        @Environment(\.nativeRootNotice) private var rootNotice
        @Environment(\.dynamicTypeSize) private var textSize
        @Environment(\.layoutDirection) private var direction
        @State private var leadingEdge: CGFloat?

        var body: some View {
            let notice = isSearchPresented ? nil : rootNotice
            if notice != nil || lead != nil {
                if placement == .list {
                    Section {
                        EmptyView()
                    } header: {
                        rows(notice)
                            .accessibilityElement(children: .contain)
                            .listRowInsets(EdgeInsets())
                    }
                    .listSectionSpacing(.custom(12))
                } else {
                    rows(notice)
                }
            }
        }

        private func rows(_ notice: AnyView?) -> some View {
            VStack(alignment: .leading, spacing: 0) {
                if let notice {
                    notice
                        .padding(.leading, rowInset)
                        .padding(.trailing, placement == .list ? 0 : 16)
                        .textCase(nil)
                        .accessibilityElement(children: .contain).accessibilityIdentifier("shell.rootNotice")
                }
                if let lead { measured(lead) }
            }
            .padding(.leading, min(shift - baseInset, 0))
            .frame(maxWidth: .infinity, alignment: .leading)
            .onGeometryChange(for: CGFloat.self) { [direction] proxy in
                proxy.leadingEdge(in: direction)
            } action: { edge in
                leadingEdge = edge
            }
        }

        private var lead: AnyView? {
            let visiblePeriod = isSearchPresented ? nil : period
            let hasUnitSwitch = showsUnitSwitch || shell?.lifeTimeUnit == true
            let trailing: CGFloat = placement == .list ? 0 : 16
            if let visiblePeriod, !textSize.isAccessibilitySize {
                return AnyView(
                    HStack(spacing: 8) {
                        visiblePeriod.frame(maxWidth: .infinity, alignment: .leading)
                        if hasUnitSwitch { NativeUnitSwitch().padding(.trailing, trailing) }
                    })
            }
            guard hasUnitSwitch else { return visiblePeriod }
            return AnyView(
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 0) {
                        Spacer(minLength: 0)
                        NativeUnitSwitch()
                    }
                    .padding(.horizontal, placement == .list ? 0 : 16)
                    if let visiblePeriod { visiblePeriod }
                })
        }

        private func measured(_ period: AnyView) -> some View {
            period
                .environment(\.nativeRootPeriodInset, rowInset)
                .frame(maxWidth: .infinity, alignment: .leading)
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

        private var baseInset: CGFloat { placement == .list ? 0 : 16 }

        private var rowInset: CGFloat { placement == .list ? 0 : max(shift, baseInset) }

        private var shift: CGFloat {
            guard let titleEdge, let leadingEdge else { return baseInset }
            return titleEdge - leadingEdge
        }
    }

    struct RootChrome: ViewModifier {
        let destination: RootDestination
        let isSearchPresented: Binding<Bool>
        var mood: LumenMood = .neutral
        @Environment(\.horizontalSizeClass) private var horizontalSizeClass
        @Environment(\.dynamicTypeSize) private var textSize
        @Environment(\.dismissSearch) private var dismissSearch
        @Environment(\.layoutDirection) private var direction
        @State private var isHeaderVisible = true
        @State private var periodName: String?
        @State private var isPastTitle = false
        @State private var inlineTitleWidth: CGFloat = 0
        @State private var bar: CGRect = .zero
        @State private var itemWidths = RootBarItemWidths()
        @Environment(\.lifeTimeUnit) private var lifeTimeUnit

        func body(content: Content) -> some View {
            content
                .modifier(RootTopGeometry(isPastTitle: $isPastTitle))
                .modifier(LumenRootBackdrop(mood: lifeTimeUnit ? .life : mood, optics: destination == .overview))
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
                .onPreferenceChange(NativeRootPeriodName.self) { name in
                    if let name { periodName = name.isEmpty ? nil : name }
                }
                .onPreferenceChange(NativeRootHeaderVisibility.self) { visible in
                    if isHeaderVisible != visible { isHeaderVisible = visible }
                }
                .safeAreaInset(edge: .bottom, spacing: 0) { NativeRootAccessBanner() }
                .background { inlineTitleMeasure }
                .background { addLabelMeasure }
                .onGeometryChange(for: CGRect.self) { proxy in
                    let frame = proxy.frame(in: .global)
                    return CGRect(
                        x: frame.minX.withoutLayoutNoise, y: 0, width: frame.width.withoutLayoutNoise, height: 0)
                } action: { frame in
                    bar = frame
                }
                .onChange(of: textSize) { _, _ in measureAddAgain() }
                .onChange(of: horizontalSizeClass) { _, _ in measureAddAgain() }
                .navigationTitle(Text.shell(LocalizedStringKey(destination.titleKey)))
                .navigationSubtitle(Text(verbatim: collapsedPeriod ?? ""))
                .toolbarTitleDisplayMode(
                    destination == .transactions && isSearchPresented.wrappedValue ? .inline : .large
                )
                .toolbar { toolbar }
        }

        private var headerShown: Bool { periodName == nil ? !isPastTitle : isHeaderVisible }

        private var showsAddWord: Bool {
            guard !textSize.isAccessibilitySize, horizontalSizeClass != .regular else { return false }
            return itemWidths.wordFits(
                titleWidth: headerShown ? nil : inlineTitleWidth, bar: bar, direction: direction)
        }

        private func measureAddAgain() {
            if !showsAddWord { itemWidths.addWord = nil }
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
                    isHeaderVisible: headerShown,
                    showsAddWord: showsAddWord,
                    itemWidths: $itemWidths
                )
            }
        }

        private var inlineTitleMeasure: some View {
            VStack {
                Text.shell(LocalizedStringKey(destination.titleKey))
                    .font(Font.allo(.body, weight: .medium))
                if let periodName { Text(verbatim: periodName).font(Font.allo(.subheadline)) }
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

        private var addLabelMeasure: some View {
            HStack {
                Image(systemName: "plus")
                Text.shell("Add")
            }
            .font(Font.allo(.body, weight: .medium))
            .dynamicTypeSize(...DynamicTypeSize.xxLarge)
            .fixedSize()
            .hidden()
            .onGeometryChange(for: CGFloat.self) { proxy in
                proxy.size.width
            } action: { width in
                itemWidths.addLabel = width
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

    private struct RootTopGeometry: ViewModifier {
        @Binding var isPastTitle: Bool
        @Environment(\.nativeReadableInset) private var readableInset
        @Environment(\.layoutDirection) private var direction
        @State private var titleEdge: CGFloat?

        func body(content: Content) -> some View {
            content
                .environment(\.nativeRootTitleEdge, titleEdge)
                .onGeometryChange(for: CGFloat.self) { [readableInset, direction] proxy in
                    let margin: CGFloat = proxy.size.width >= 414 ? 20 : 16
                    return (proxy.leadingEdge(in: direction) - readableInset + margin).withoutLayoutNoise
                } action: { edge in
                    titleEdge = edge
                }
                .onScrollGeometryChange(for: Bool.self) { geometry in
                    geometry.contentOffset.y + geometry.contentInsets.top > 44
                } action: { _, past in
                    isPastTitle = past
                }
        }
    }

    extension GeometryProxy {
        nonisolated fileprivate func leadingEdge(in direction: LayoutDirection) -> CGFloat {
            let frame = frame(in: .global)
            return (direction == .rightToLeft ? -frame.maxX : frame.minX).withoutLayoutNoise
        }
    }

    nonisolated extension CGFloat {
        fileprivate var withoutLayoutNoise: CGFloat { (self * 1000).rounded() / 1000 }
    }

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
        @Entry var nativeRootNotice: AnyView?
    }

    extension EnvironmentValues {
        @Entry var nativeRootTitleEdge: CGFloat?
        @Entry var nativeRootPeriodInset: CGFloat = 0
    }

    extension View {
        func rootChrome(
            for destination: RootDestination, search: Binding<Bool> = .constant(false), mood: LumenMood = .neutral
        ) -> some View {
            modifier(RootChrome(destination: destination, isSearchPresented: search, mood: mood))
        }
    }
#endif
