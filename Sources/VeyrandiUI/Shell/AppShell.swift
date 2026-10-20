#if os(iOS)
    public import SwiftUI
    import VeyrandiCore

    /// The native app shell. One `TabView` hosts the five root destinations with width-based navigation.
    /// The shell never swaps the container when the size class changes. The shell state holds one open modal
    /// route: Add uses a full-screen cover and Settings uses a sheet. The environment values and tint
    /// (`shellEnvironment(_:)`) sit above both presenters. The Hide amounts flag reaches every destination and modal
    /// as `\.amountsHidden`. One scene-local privacy window covers the container and native presentations.
    @MainActor
    public struct AppShell: View {
        private let state: ShellState
        private let ledger: NativeLedgerSession
        @Environment(\.horizontalSizeClass) private var horizontalSizeClass

        public init(state: ShellState, ledger: NativeLedgerSession) {
            self.state = state
            self.ledger = ledger
        }

        public var body: some View {
            Group {
                if ledger.book == nil {
                    startup
                } else if ledger.book?.accounts.isEmpty == true {
                    NativeSetupView(purpose: .firstAccount, onAccepted: {})
                } else {
                    tabs
                }
            }
            .environment(ledger)
            .shellEnvironment(state)
            .task { if ledger.book == nil { await ledger.load() } }
        }

        private var startup: some View {
            Group {
                if ledger.failure != nil {
                    ContentUnavailableView {
                        Label {
                            Text.shell("Your records could not be opened.")
                        } icon: {
                            Image(systemName: "exclamationmark.circle")
                        }
                    } actions: {
                        Button {
                            Task { await ledger.load() }
                        } label: {
                            Text.shell("Retry")
                        }
                        .buttonStyle(.actionCapsule)
                    }
                } else {
                    ProgressView()
                }
            }
        }

        private var tabs: some View {
            @Bindable var state = state
            return adaptivePlacement(
                TabView(selection: $state.selection) {
                    ForEach(RootDestination.allCases, id: \.self) { destination in
                        Tab(value: destination) {
                            DestinationStack(destination: destination)
                        } label: {
                            Label {
                                Text.shell(LocalizedStringKey(destination.titleKey))
                            } icon: {
                                Image(systemName: destination.symbolName)
                            }
                        }
                        .accessibilityIdentifier(destination.accessibilityIdentifier)
                    }
                }
            )
            .tabViewStyle(.sidebarAdaptable)
            .defaultAdaptableTabBarPlacement(.automatic)
            .tabViewSidebarHeader {
                HStack {
                    SpaceMonogram(space: state.space, fill: .neutral)
                    Text(verbatim: state.space.name)
                }
            }
            .fullScreenCover(isPresented: presentation(for: .add), onDismiss: state.sheetDidDismiss) {
                AddSheet()
            }
            .sheet(isPresented: presentation(for: .settings), onDismiss: state.sheetDidDismiss) {
                SheetScaffold {
                    SettingsSheet()
                }
            }
        }

        @ViewBuilder
        private func adaptivePlacement(_ content: some View) -> some View {
            if #available(iOS 27.0, *) {
                content.defaultTabBarPlacement(horizontalSizeClass == .regular ? .sidebar : .tabBar)
            } else {
                content
            }
        }

        private func presentation(for route: ShellSheet) -> Binding<Bool> {
            Binding(
                get: { state.sheet == route },
                set: { presented in
                    guard !presented, state.sheet == route else { return }
                    state.sheet = nil
                })
        }
    }

    extension View {
        /// The environment of the shell: the state, the Hide amounts flag, and the tint. `AppShell` applies it above
        /// both modal presenters, and snapshot cases apply it to hosted content, so both give the same values.
        @MainActor
        func shellEnvironment(_ state: ShellState) -> some View {
            modifier(ShellEnvironmentModifier(state: state))
        }
    }

    private struct ShellEnvironmentModifier: ViewModifier {
        let state: ShellState
        @Environment(\.nativePalette) private var palette

        func body(content: Content) -> some View {
            content.environment(state)
                .environment(\.amountsHidden, state.amountsHidden)
                .tint(ShellTint.color(for: palette))
        }
    }
#endif
