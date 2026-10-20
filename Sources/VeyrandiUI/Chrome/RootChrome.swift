#if os(iOS)
    public import SwiftUI
    import UIKit

    /// Required space command plus optional app content, owned below each root's environment boundary.
    struct NativeRootHeader: View {
        enum Placement { case list, scroll }
        var placement: Placement = .list
        var isSearchPresented = false
        @Environment(\.nativeRootHeader) private var rootHeader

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
                if let rootHeader { rootHeader }
            }
        }

        private var spaceCommand: some View {
            HStack {
                SpaceMenu()
                Spacer(minLength: 0)
            }
            .textCase(nil)
            .accessibilityElement(children: .contain)
        }
    }

    /// The system large title and root toolbar. Scroll content owns the space Menu.
    struct RootChrome: ViewModifier {
        let destination: RootDestination
        let isSearchPresented: Binding<Bool>
        @Environment(\.horizontalSizeClass) private var horizontalSizeClass
        @Environment(\.dismissSearch) private var dismissSearch

        func body(content: Content) -> some View {
            content
                .environment(\.shellRootDestination, destination)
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
                            isRegularWidth: horizontalSizeClass == .regular
                        )
                    }
                }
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
        /// state of the field, so that the Search item can present it.
        func rootChrome(for destination: RootDestination, search: Binding<Bool> = .constant(false)) -> some View {
            modifier(RootChrome(destination: destination, isSearchPresented: search))
        }
    }
#endif
