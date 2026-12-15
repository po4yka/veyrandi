#if os(iOS)
    import Combine
    public import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    @MainActor
    public struct AppShell: View {
        private let state: ShellState
        private let ledger: NativeLedgerSession
        @State private var addPresentationActive = false
        @State private var settingsPresentationActive = false
        @State private var budgetNotice = NativeBudgetUndoNotice()
        @State private var recordNotice = NativeRecordUndoNotice()
        @Environment(\.horizontalSizeClass) private var horizontalSizeClass
        @Environment(\.applicationLockSession) private var lock
        @Environment(\.dynamicTypeSize) private var textSize
        @Environment(\.nativeBookWritable) private var writable
        @Environment(\.nativeRootNotice) private var rootNotice

        public init(state: ShellState, ledger: NativeLedgerSession) {
            self.state = state
            self.ledger = ledger
        }

        public var body: some View {
            Group {
                if ledger.book == nil {
                    startup
                } else if ledger.book?.accounts.isEmpty == true {
                    NativeSetupView(purpose: .firstAccount, now: ledger.instant(nil), onAccepted: {})
                } else {
                    tabs
                }
            }
            .nativePurchaseCheckRequests()
            .environment(RouteDestination { AnyView(ShellRouteView(route: $0)) })
            .environment(ledger)
            .environment(budgetNotice)
            .environment(recordNotice)
            .onChange(of: ledger.spaceID) { _, _ in
                recordNotice.clear(); budgetNotice.clear()
            }
            .overlay { NativeUnitRing(state: state) }
            .shellEnvironment(state)
            .modifier(ShellClockModifier(state: state, ledger: ledger))
            .modifier(NativeWindowWidthReader())
            #if DEBUG
                .preferredColorScheme(LumenLaunchArgument.string("overview-probe-scheme") == "dark" ? .dark : nil)
            #endif
            .task { if ledger.book == nil { await ledger.load() } }
        }

        private var addRequested: Binding<Bool> {
            Binding(
                get: { state.sheet == .add && writable && !settingsPresentationActive },
                set: { if !$0 { state.dismiss(.add) } }
            )
        }

        private var settingsRequested: Binding<Bool> {
            Binding(
                get: { state.sheet == .settings && !addPresentationActive },
                set: { if !$0 { state.dismiss(.settings) } }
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
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .lumenPage()
        }

        private var tabs: some View {
            @Bindable var state = state
            return TabView(selection: $state.selection) {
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
            .defaultTabBarPlacement(.sidebar)
            .focusedSceneValue(
                \.shellCommands,
                ShellCommandContext(
                    state: state,
                    recordPanes: TransactionsRecordPane.shown(widthClass: horizontalSizeClass, textSize: textSize),
                    locked: lock?.shouldCover == true, writable: writable)
            )
            .tabViewStyle(.sidebarAdaptable)
            .defaultAdaptableTabBarPlacement(.automatic)
            .tabViewSidebarHeader { SidebarSpaceButton().shellEnvironment(state) }
            .tabViewSidebarBottomBar { SidebarSettingsButton().shellEnvironment(state) }
            .tabViewBottomAccessory(isEnabled: rootNotice != nil) {
                rootNotice.accessibilityElement(children: .contain).accessibilityIdentifier("shell.rootNotice")
            }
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
    }

    extension View {
        @MainActor
        func shellEnvironment(_ state: ShellState) -> some View {
            modifier(ShellEnvironmentModifier(state: state))
        }
    }

    private struct ShellEnvironmentModifier: ViewModifier {
        let state: ShellState
        @Environment(\.nativePalette) private var palette
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @Environment(\.unitRingShaderAvailable) private var shaderAvailable
        @State private var lowPower = ProcessInfo.processInfo.isLowPowerModeEnabled
        @Environment(\.nativePurchases) private var purchases
        @Environment(\.nativeLifeSession) private var life
        @Environment(\.nativeCurrencySession) private var currency

        func body(content: Content) -> some View {
            let time = purchases.flatMap {
                NativeLifeTime(
                    settings: $0.book.settings, jobs: life?.book?.jobs ?? [], rates: currency?.value?.activeRates)
            }
            content.environment(state)
                .environment(\.amountsHidden, state.amountsHidden)
                .environment(\.nativeLifeTime, time)
                .environment(\.lifeTimeUnit, state.lifeTimeUnit && time != nil && !state.amountsHidden)
                .environment(
                    \.animatesUnitRing,
                    !reduceMotion && !lowPower && !state.amountsHidden && shaderAvailable
                )
                .onReceive(
                    NotificationCenter.default.publisher(for: .NSProcessInfoPowerStateDidChange).receive(
                        on: DispatchQueue.main)
                ) { _ in
                    lowPower = ProcessInfo.processInfo.isLowPowerModeEnabled
                }
                .tint(ShellTint.color(for: palette))
        }
    }

    private struct ShellClockModifier: ViewModifier {
        let state: ShellState
        let ledger: NativeLedgerSession
        @Environment(\.scenePhase) private var scenePhase
        private static let timeChange = NotificationCenter.default.publisher(
            for: UIApplication.significantTimeChangeNotification)

        func body(content: Content) -> some View {
            content
                .onChange(of: scenePhase) { _, phase in
                    if phase == .active { state.setClock(ledger.instant(nil)) }
                }
                .onReceive(Self.timeChange) { _ in state.setClock(ledger.instant(nil)) }
        }
    }
#endif
