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

        var body: some View {
            Group {
                if !isSearchPresented {
                    if placement == .list {
                        Section {
                            EmptyView()
                        } header: {
                            measured.listRowInsets(EdgeInsets())
                        }
                    } else {
                        measured
                    }
                }
                // The header sits on the open page: a list gives it no row surface (DESIGN.md section 9).
                if let rootHeader { rootHeader.listRowBackground(Color.clear) }
            }
        }

        /// The period row, or a marker of one point on a root with no period.
        private var measured: some View {
            Group {
                if let period { period } else { Color.clear.frame(height: 1).accessibilityHidden(true) }
            }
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
    }

    /// The system large title, the root toolbar, and the aurora behind the page. Scroll content owns the period row.
    struct RootChrome: ViewModifier {
        let destination: RootDestination
        let isSearchPresented: Binding<Bool>
        var mood: LumenMood = .neutral
        @Environment(\.horizontalSizeClass) private var horizontalSizeClass
        @Environment(\.dismissSearch) private var dismissSearch
        @State private var isHeaderVisible = true
        @State private var periodName: String?

        func body(content: Content) -> some View {
            content
                .modifier(LumenRootBackdrop(mood: mood))
                .environment(\.shellRootDestination, destination)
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
                // A lazy list removes the row when it scrolls out, so the last name stays for the subtitle.
                .onPreferenceChange(NativeRootPeriodName.self) { name in
                    if let name { periodName = name }
                }
                .onPreferenceChange(NativeRootHeaderVisibility.self) { visible in
                    if isHeaderVisible != visible { isHeaderVisible = visible }
                }
                .safeAreaInset(edge: .bottom, spacing: 0) { NativeRootAccessBanner() }
                .navigationTitle(Text.shell(LocalizedStringKey(destination.titleKey)))
                .toolbarTitleDisplayMode(
                    destination == .transactions && isSearchPresented.wrappedValue && horizontalSizeClass == .regular
                        ? .inline : .large
                )
                .toolbar {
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
                            isHeaderVisible: isHeaderVisible,
                            periodName: periodName
                        )
                    }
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
        /// The destination whose chrome contains the view. Header controls use it to claim focus after a sheet.
        @Entry var shellRootDestination: RootDestination?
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
