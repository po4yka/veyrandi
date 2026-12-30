#if os(iOS)
    import Combine
    public import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    @MainActor
    public struct AppShell: View {
        private let state: ShellState
        private let ledger: NativeLedgerSession?
        private let opensSetup: Bool
        private let example: Bool
        @State private var finishingSetup = false
        @State private var addPresentationActive = false
        @State private var settingsPresentationActive = false
        @State private var sidebarShown = false
        @State private var dropRefused = false
        @State private var budgetNotice = NativeBudgetUndoNotice()
        @State private var recordNotice = NativeRecordUndoNotice()
        @Environment(\.horizontalSizeClass) private var horizontalSizeClass
        @Environment(\.applicationLockSession) private var lock
        @Environment(\.dynamicTypeSize) private var textSize
        @Environment(\.layoutDirection) private var layoutDirection
        @Environment(\.nativeBookWritable) private var writable
        @Environment(\.nativePalette) private var palette
        @Environment(\.colorScheme) private var colorScheme

        public init(
            state: ShellState, ledger: NativeLedgerSession?, opensSetup: Bool = false, example: Bool = false
        ) {
            self.state = state
            self.ledger = ledger
            self.opensSetup = opensSetup
            self.example = example
        }

        public var body: some View {
            Group {
                if let ledger, ledger.book == nil, ledger.failure != nil {
                    openFailure(ledger)
                } else if let ledger, ledger.book?.accounts.isEmpty == true || finishingSetup {
                    NativeFirstSetup(
                        personal: state.space.isPersonal && !example, now: ledger.instant(nil),
                        finishing: $finishingSetup)
                } else if opensSetup, !isOpen {
                    loadingElement.lumenPage()
                } else {
                    tabs.overlay { if !isOpen { loadingElement } }
                }
            }
            .nativePurchaseCheckRequests()
            .environment(RouteDestination { AnyView(ShellRouteView(route: $0)) })
            .environment(ledger)
            .environment(budgetNotice)
            .environment(recordNotice)
            .onChange(of: ledger?.spaceID) { _, _ in
                recordNotice.clear(); budgetNotice.clear(); finishingSetup = false
            }
            .overlay { NativeUnitRing(state: state) }
            .shellEnvironment(state)
            .modifier(ShellClockModifier(state: state, ledger: ledger))
            .modifier(NativeWindowWidthReader())
            #if DEBUG
                .preferredColorScheme(LumenLaunchArgument.string("overview-probe-scheme") == "dark" ? .dark : nil)
            #endif
            .task { NativeDroppedFile.clearFolder() }
            .task(id: ledger?.spaceID) { if let ledger, ledger.book == nil { await ledger.load() } }
        }

        private var isOpen: Bool { ledger?.book != nil }

        private var loadingElement: some View {
            Color.clear.accessibilityRepresentation { ProgressView().accessibilityIdentifier("shell.loading") }
        }

        private var addRequested: Binding<Bool> {
            Binding(
                get: { state.sheet == .add && isOpen && writable && !settingsPresentationActive },
                set: { if !$0 { state.dismiss(.add) } }
            )
        }

        private var dropEnabled: Bool {
            isOpen && writable && state.sheet == nil && lock?.shouldCover != true
        }

        private var settingsRequested: Binding<Bool> {
            Binding(
                get: { state.sheet == .settings && isOpen && !addPresentationActive },
                set: { if !$0 { state.dismiss(.settings) } }
            )
        }

        private func settingsDidDismiss() {
            settingsPresentationActive = false
            state.sheetDidDismiss()
        }

        private func openFailure(_ ledger: NativeLedgerSession) -> some View {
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
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .lumenPage()
        }

        private var tabs: some View {
            @Bindable var state = state
            return TabView(selection: $state.selection) {
                ForEach(RootDestination.allCases, id: \.self) { destination in
                    Tab(value: destination) {
                        DestinationStack(destination: destination)
                            .id(layoutDirection)
                            .allowsHitTesting(isOpen)
                            .background { ShellAccessibilityGate(isHidden: !isOpen) }
                            .background { ShellSidebarReader(shown: $sidebarShown) }
                            .tint(ShellTint.color(for: palette))
                    } label: {
                        Label {
                            if sidebarShown && textSize.isAccessibilitySize {
                                SidebarWords(key: destination.titleKey)
                            } else {
                                Text.shell(LocalizedStringKey(destination.titleKey))
                            }
                        } icon: {
                            if !(sidebarShown && textSize.isAccessibilitySize) {
                                Image(destination.symbolName, bundle: .presentation)
                            }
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
                    locked: lock?.shouldCover == true || !isOpen, writable: writable)
            )
            .tabViewStyle(.sidebarAdaptable)
            .defaultAdaptableTabBarPlacement(.automatic)
            .tabViewSidebarHeader { SidebarSpaceButton().allowsHitTesting(isOpen).shellEnvironment(state) }
            .tabViewSidebarBottomBar {
                SidebarSettingsButton().allowsHitTesting(isOpen).shellEnvironment(state)
                    .environment(\.dynamicTypeSize, textSize)
            }
            .tint(
                sidebarShown && colorScheme == .dark
                    ? ShellTint.darkSidebar(for: palette) : ShellTint.color(for: palette)
            )
            .lumenPageHidden(settingsPresentationActive)
            .nativeAddSheet(
                isPresented: addRequested,
                onDismiss: state.sheetDidDismiss,
                onPresentationChange: { addPresentationActive = $0 }
            )
            .dropDestination(for: NativeDroppedFile.self, isEnabled: dropEnabled) { files, _ in
                guard dropEnabled else { return }
                guard let receipt = files.lazy.compactMap(\.receipt).first else {
                    dropRefused = true
                    return
                }
                state.receiveDrop(receipt)
            }
            .alert(Text.shell("This file cannot be added"), isPresented: $dropRefused) {
                Button(role: .cancel) {
                } label: {
                    Text.shell("OK")
                }
            } message: {
                Text.shell("Drop an image or a PDF of a receipt.")
            }
            .fullScreenCover(isPresented: settingsRequested, onDismiss: settingsDidDismiss) {
                SheetScaffold {
                    SettingsSheet()
                }
                .onAppear { settingsPresentationActive = true }
            }
        }
    }

    private struct ShellSidebarReader: View {
        @Binding var shown: Bool
        @Environment(\.tabBarPlacement) private var placement

        var body: some View {
            Color.clear.onChange(of: placement == .sidebar, initial: true) { _, sidebar in shown = sidebar }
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
        let ledger: NativeLedgerSession?
        @Environment(\.scenePhase) private var scenePhase
        private static let timeChange = NotificationCenter.default.publisher(
            for: UIApplication.significantTimeChangeNotification)

        func body(content: Content) -> some View {
            content
                .onChange(of: scenePhase) { _, phase in
                    if phase == .active, let ledger { state.setClock(ledger.instant(nil)) }
                }
                .onReceive(Self.timeChange) { _ in if let ledger { state.setClock(ledger.instant(nil)) } }
        }
    }
#endif
