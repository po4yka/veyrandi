#if os(iOS)
    public import SwiftUI
    import UIKit

    /// Required space command plus optional app content, owned below each root's environment boundary.
    struct NativeRootHeader: View {
        enum Placement { case list, scroll }
        var placement: Placement = .list
        var isSearchPresented = false
        /// A control on the trailing side of the space Menu, such as the Overview month stepper.
        var trailing: AnyView?
        @Environment(\.nativeRootHeader) private var rootHeader
        @Environment(\.dynamicTypeSize) private var textSize

        var body: some View {
            Group {
                if !isSearchPresented {
                    if placement == .list {
                        Section {
                            EmptyView()
                        } header: {
                            spaceCommand
                        }
                    } else {
                        spaceCommand
                    }
                }
                // The header sits on the open page: a list gives it no row surface (DESIGN.md section 9).
                if let rootHeader { rootHeader.listRowBackground(Color.clear) }
            }
        }

        @ViewBuilder private var spaceCommand: some View {
            if let trailing, textSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: 8) {
                    spaceMenuRow
                    trailing
                }
            } else {
                spaceMenuRow
            }
        }

        private var spaceMenuRow: some View {
            HStack {
                SpaceMenu()
                    .background {
                        GeometryReader { proxy in
                            Color.clear.preference(
                                key: NativeRootSpaceMenuGeometry.self,
                                value: .init(menus: [proxy.frame(in: .global)]))
                        }
                        .allowsHitTesting(false)
                    }
                Spacer(minLength: 0)
                if let trailing, !textSize.isAccessibilitySize { trailing }
            }
            .textCase(nil)
            .accessibilityElement(children: .contain)
        }

    }

    /// The system large title, the root toolbar, and the aurora behind the page. Scroll content owns the space Menu.
    struct RootChrome: ViewModifier {
        let destination: RootDestination
        let isSearchPresented: Binding<Bool>
        var mood: LumenMood = .neutral
        @Environment(\.horizontalSizeClass) private var horizontalSizeClass
        @Environment(\.dismissSearch) private var dismissSearch
        @State private var isSpaceMenuVisible = true

        func body(content: Content) -> some View {
            content
                .modifier(LumenRootBackdrop(mood: mood))
                .environment(\.shellRootDestination, destination)
                .transformAnchorPreference(key: NativeRootSpaceMenuGeometry.self, value: .bounds) { value, anchor in
                    value.viewport = anchor
                }
                .backgroundPreferenceValue(NativeRootSpaceMenuGeometry.self) { geometry in
                    GeometryReader { proxy in
                        Color.clear.preference(
                            key: NativeRootSpaceMenuVisibility.self,
                            value: menuIsVisible(geometry, in: proxy))
                    }
                    .allowsHitTesting(false)
                }
                .onPreferenceChange(NativeRootSpaceMenuVisibility.self) { visible in
                    if isSpaceMenuVisible != visible { isSpaceMenuVisible = visible }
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
                            isSpaceMenuVisible: isSpaceMenuVisible
                        )
                    }
                }
        }

        private func menuIsVisible(_ geometry: NativeRootSpaceMenuGeometry.Value, in proxy: GeometryProxy) -> Bool {
            guard !geometry.menus.isEmpty else { return false }
            guard let anchor = geometry.viewport else { return true }
            let origin = proxy.frame(in: .global).origin
            let viewport = proxy[anchor].offsetBy(dx: origin.x, dy: origin.y)
            guard validBounds(viewport) else { return true }
            return geometry.menus.contains { menu in
                guard validBounds(menu) else { return true }
                let intersection = menu.intersection(viewport)
                return !intersection.isNull && intersection.width > 0 && intersection.height > 0
            }
        }

        private func validBounds(_ bounds: CGRect) -> Bool {
            bounds.minX.isFinite && bounds.minY.isFinite && bounds.width.isFinite && bounds.height.isFinite
                && bounds.width > 0 && bounds.height > 0
        }
    }

    /// Global Menu frames cross native List hosts; only the root resolves an anchor in its own host.
    nonisolated private struct NativeRootSpaceMenuGeometry: PreferenceKey {
        struct Value {
            var menus: [CGRect] = []
            var viewport: Anchor<CGRect>?
        }

        static var defaultValue: Value { Value() }

        static func reduce(value: inout Value, nextValue: () -> Value) {
            let next = nextValue()
            value.menus.append(contentsOf: next.menus)
            if let viewport = next.viewport { value.viewport = viewport }
        }
    }

    nonisolated private struct NativeRootSpaceMenuVisibility: PreferenceKey {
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
