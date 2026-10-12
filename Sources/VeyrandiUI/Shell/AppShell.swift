#if os(iOS)
    public import SwiftUI

    /// The native app shell. One `TabView` hosts the five root destinations: a tab bar on iPhone and a sidebar on
    /// iPad. The shell never swaps the container when the size class changes. The shell state also holds the one open
    /// sheet. The environment values and the tint (`shellEnvironment(_:)`) sit above the sheet, so the sheet shares
    /// them. The Hide amounts flag reaches every destination and every sheet as `\.amountsHidden`. One scene-local
    /// privacy window covers the container and native presentations, including the sheet and its dimming view.
    @MainActor
    public struct AppShell: View {
        private let state: ShellState

        public init(state: ShellState) {
            self.state = state
        }

        public var body: some View {
            @Bindable var state = state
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
            .tabViewStyle(.sidebarAdaptable)
            .defaultAdaptableTabBarPlacement(.sidebar)
            .tabViewSidebarHeader {
                HStack {
                    SpaceMonogram(space: state.space, fill: .neutral)
                    Text(verbatim: state.space.name)
                }
            }
            .sheet(item: $state.sheet, onDismiss: state.sheetDidDismiss) { sheet in
                SheetScaffold {
                    switch sheet {
                    case .add: AddSheet()
                    case .settings: SettingsSheet()
                    }
                }
            }
            .privacyCover(state: state)
            .shellEnvironment(state)
        }
    }

    extension View {
        /// The environment of the shell: the state, the Hide amounts flag, and the tint. `AppShell` applies it above
        /// the sheet, and the snapshot cases apply it to hosted content, so both give the same values.
        @MainActor
        func shellEnvironment(_ state: ShellState) -> some View {
            environment(state)
                .environment(\.amountsHidden, state.amountsHidden)
                .tint(Color(ShellTint.assetName, bundle: VeyrandiTypography.localizationBundle))
        }
    }
#endif
