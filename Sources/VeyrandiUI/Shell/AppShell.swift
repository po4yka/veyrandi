#if os(iOS)
    public import SwiftUI
    import VeyrandiCore

    /// The native app shell. One `TabView` hosts the five root destinations with width-based navigation.
    /// The shell never swaps the container when the size class changes. The shell state holds one open modal
    /// route: Add uses a medium native sheet and Settings uses a full-screen cover. The environment values and tint
    /// (`shellEnvironment(_:)`) sit above both presenters. The Hide amounts flag reaches every destination and modal
    /// as `\.amountsHidden`. One scene-local privacy window covers the container and native presentations.
    @MainActor
    public struct AppShell: View {
        private let state: ShellState
        private let ledger: NativeLedgerSession
        @State private var addPresentationActive = false
        @State private var settingsPresentationActive = false
        /// The last budget write of this space. One store serves every tab, so a removal from any stack reaches the
        /// Planning notice.
        @State private var budgetNotice = NativeBudgetUndoNotice()
        /// The last Trash or in-place edit of a record, reachable from every stack that opens a record.
        @State private var recordNotice = NativeRecordUndoNotice()
        @Environment(\.horizontalSizeClass) private var horizontalSizeClass
        @Environment(\.applicationLockSession) private var lock
        @Environment(\.dynamicTypeSize) private var textSize
        @Environment(\.nativeBookWritable) private var writable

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
            // Below the shell environment, so the check that Shortcuts or Siri asked for has the ledger of the book.
            .nativePurchaseCheckRequests()
            .environment(ledger)
            .environment(budgetNotice)
            .environment(recordNotice)
            .onChange(of: ledger.spaceID) { _, _ in
                recordNotice.clear(); budgetNotice.clear()
            }
            .shellEnvironment(state)
            .modifier(ShellClockModifier(state: state))
            .modifier(NativeWindowWidthReader())
            .task { if ledger.book == nil { await ledger.load() } }
        }

        private var addRequested: Binding<Bool> {
            Binding(
                // A Viewer reaches Add from no control, and a calendar day, a shortcut or a widget opens nothing.
                get: { state.sheet == .add && writable && !settingsPresentationActive },
                set: { if !$0, state.sheet == .add { state.sheet = nil } }
            )
        }

        private var settingsRequested: Binding<Bool> {
            Binding(
                get: { state.sheet == .settings && !addPresentationActive },
                set: { if !$0, state.sheet == .settings { state.sheet = nil } }
            )
        }

        private func settingsDidDismiss() {
            settingsPresentationActive = false
            state.sheetDidDismiss()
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
            .focusedSceneValue(
                \.shellCommands,
                ShellCommandContext(
                    state: state,
                    recordPanes: TransactionsRecordPane.shown(widthClass: horizontalSizeClass, textSize: textSize),
                    locked: lock?.shouldCover == true, writable: writable)
            )
            .tabViewStyle(.sidebarAdaptable)
            .defaultAdaptableTabBarPlacement(.automatic)
            // The system hosts the sidebar header and bottom bar outside the shell environment.
            .tabViewSidebarHeader { SidebarSpaceButton().shellEnvironment(state) }
            .tabViewSidebarBottomBar { SidebarSettingsButton().shellEnvironment(state) }
            .nativeAddSheet(
                isPresented: addRequested,
                onDismiss: state.sheetDidDismiss,
                onPresentationChange: { addPresentationActive = $0 }
            )
            .fullScreenCover(isPresented: settingsRequested, onDismiss: settingsDidDismiss) {
                SheetScaffold {
                    SettingsSheet()
                }
                .onAppear { settingsPresentationActive = true }
            }
        }

        /// Asks for the sidebar at each width. The system shows the tab bar at compact width by itself. A placement
        /// that follows the size class makes the system present each open sheet of a tab again when a regular-width
        /// iPhone rotates to portrait, and the sheet loses its input.
        @ViewBuilder
        private func adaptivePlacement(_ content: some View) -> some View {
            if #available(iOS 27.0, *) {
                content.defaultTabBarPlacement(.sidebar)
            } else {
                content
            }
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

    private struct ShellClockModifier: ViewModifier {
        let state: ShellState
        @Environment(\.scenePhase) private var scenePhase
        private static let timeChange = NotificationCenter.default.publisher(
            for: UIApplication.significantTimeChangeNotification)

        func body(content: Content) -> some View {
            content
                .onChange(of: scenePhase) { _, phase in
                    if phase == .active { state.setClock(Date()) }
                }
                .onReceive(Self.timeChange) { _ in state.setClock(Date()) }
        }
    }
#endif
