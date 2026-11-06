#if os(iOS)
    public import SwiftUI
    import UIKit
    import VeyrandiApplication
    import VeyrandiCore

    private struct NativePrivacyPresentation {
        var appearance: NativeAppearanceMode = .system
        var palette: NativePalette = .slate
        var locale: Locale = .current
    }

    private struct ApplicationLockSessionKey: EnvironmentKey {
        static let defaultValue: AppLockSession? = nil
    }

    extension EnvironmentValues {
        var applicationLockSession: AppLockSession? {
            get { self[ApplicationLockSessionKey.self] }
            set { self[ApplicationLockSessionKey.self] = newValue }
        }
    }

    /// The opaque cover that hides the app while the scene is not active and amounts are hidden. It shows the app name
    /// only: no space, destination, amount, or chrome.
    struct PrivacyCover: View {
        var body: some View {
            Text(verbatim: AppIdentity.name)
                .font(.title.weight(.semibold))
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background { Color(uiColor: .systemBackground).ignoresSafeArea() }
                .accessibilityIdentifier("shell.privacy.cover")
        }
    }

    /// Owns the one opaque window of the anchored scene. UIKit scene notifications show it before an inactive
    /// snapshot, above native sheets and their dimming views. It never replaces the scene's key window.
    @MainActor
    private final class PrivacyWindowCoordinator {
        private struct HiddenWindow {
            weak var window: UIWindow?
            let previousValue: Bool
        }

        private var state: ShellState
        private var lockSession: AppLockSession?
        private weak var sourceWindow: UIWindow?
        private weak var scene: UIWindowScene?
        private var coverWindow: UIWindow?
        private var phase: ScenePhase = .active
        private var presentation = NativePrivacyPresentation()
        private var initialReconciliation: Task<Void, Never>?
        private var initialLockRequired = false
        private var observers: [any NSObjectProtocol] = []
        private var hiddenWindows: [HiddenWindow] = []
        private var animator: UIViewPropertyAnimator?
        private var generation: UInt = 0

        init(state: ShellState, lockSession: AppLockSession?) {
            self.state = state
            self.lockSession = lockSession
        }

        isolated deinit {
            detach()
        }

        func update(
            state: ShellState, amountsHidden: Bool, lockSession: AppLockSession?,
            presentation: NativePrivacyPresentation
        ) {
            self.state = state
            self.lockSession = lockSession
            self.presentation = presentation
            reconcile(amountsHidden: amountsHidden)
        }

        func attach(to window: UIWindow?) {
            guard sourceWindow !== window || scene !== window?.windowScene else {
                updateGeometry()
                reconcile(amountsHidden: state.amountsHidden)
                return
            }
            detach()
            guard let window, let scene = window.windowScene else { return }
            sourceWindow = window
            self.scene = scene
            switch scene.activationState {
            case .foregroundActive: phase = .active
            case .background: phase = .background
            default: phase = .inactive
            }

            // The representable can attach during SwiftUI rendering. Protect the native window now,
            // then reconcile observable lock state outside that update; scene notifications remain synchronous.
            let initialPhase = phase
            initialLockRequired =
                phase != .active && lockSession?.preference.isEnabled == true
                && lockSession?.isLocked == false && lockSession?.isAuthenticating == false
            initialReconciliation = Task { @MainActor [weak self] in
                await Task.yield()
                guard !Task.isCancelled, let self, self.sourceWindow != nil else { return }
                if self.initialLockRequired { self.updateLock(phase: initialPhase) }
                self.initialLockRequired = false
                self.updateLock(phase: self.phase)
                self.reconcile(amountsHidden: self.state.amountsHidden)
            }

            let host = UIHostingController(
                rootView: NativePrivacyGate(
                    lockSession: lockSession, isActive: phase == .active,
                    presentation: presentation))
            host.view.backgroundColor = .systemBackground
            host.view.isOpaque = true
            host.view.accessibilityViewIsModal = true
            let cover = UIWindow(windowScene: scene)
            cover.backgroundColor = .systemBackground
            cover.isOpaque = true
            cover.rootViewController = host
            coverWindow = cover
            updateGeometry()
            host.view.layoutIfNeeded()
            observeChanges(in: scene)
            reconcile(amountsHidden: state.amountsHidden)
        }

        func detach() {
            initialReconciliation?.cancel()
            initialReconciliation = nil
            initialLockRequired = false
            cancelRemoval()
            for observer in observers { NotificationCenter.default.removeObserver(observer) }
            observers.removeAll()
            coverWindow?.isHidden = true
            restoreAccessibility()
            coverWindow?.rootViewController = nil
            coverWindow?.windowScene = nil
            coverWindow = nil
            sourceWindow = nil
            scene = nil
        }

        private func observe(_ name: Notification.Name, in scene: UIWindowScene, phase: ScenePhase) {
            observers.append(
                NotificationCenter.default.addObserver(forName: name, object: scene, queue: .main) { [weak self] _ in
                    MainActor.assumeIsolated {
                        guard let self else { return }
                        self.phase = phase
                        self.updateLock(phase: phase)
                        // Read the model now: the SwiftUI update for a last-moment toggle may still be pending.
                        self.reconcile(amountsHidden: self.state.amountsHidden)
                    }
                })
        }

        private func reconcile(amountsHidden: Bool) {
            guard let coverWindow else { return }
            let covered =
                PrivacyCoverPolicy.isCovered(
                    phase: phase, amountsHidden: amountsHidden,
                    hidesInAppSwitcher: lockSession?.hidesInAppSwitcher == true)
                || lockSession?.shouldCover == true
                || initialLockRequired
                || (phase != .active && lockSession?.preference.isEnabled == true)
            if let host = coverWindow.rootViewController as? UIHostingController<NativePrivacyGate> {
                host.rootView = NativePrivacyGate(
                    lockSession: lockSession, isActive: phase == .active,
                    presentation: presentation)
            }
            if covered {
                sourceWindow?.endEditing(true)
                cancelRemoval()
                updateGeometry()
                hideOtherWindowsFromAccessibility()
                UIView.performWithoutAnimation {
                    coverWindow.alpha = 1
                    coverWindow.isHidden = false
                    coverWindow.layoutIfNeeded()
                    coverWindow.rootViewController?.view.layoutIfNeeded()
                }
            } else if !coverWindow.isHidden {
                let duration = PrivacyCoverPolicy.removalDuration(reduceMotion: UIAccessibility.isReduceMotionEnabled)
                if duration == 0 {
                    cancelRemoval()
                    finishRemoval()
                } else if animator == nil {
                    generation &+= 1
                    let expectedGeneration = generation
                    // UIKit animator: Motion has no UIKit curve yet, so the cover keeps the UIKit ease-out.
                    // swiftlint:disable:next native_motion_literal
                    let removal = UIViewPropertyAnimator(duration: duration, curve: .easeOut) {
                        coverWindow.alpha = 0
                    }
                    removal.addCompletion { [weak self, weak coverWindow] _ in
                        MainActor.assumeIsolated {
                            guard let self, self.generation == expectedGeneration,
                                self.coverWindow === coverWindow,
                                !PrivacyCoverPolicy.isCovered(
                                    phase: self.phase, amountsHidden: self.state.amountsHidden,
                                    hidesInAppSwitcher: self.lockSession?.hidesInAppSwitcher == true),
                                self.lockSession?.shouldCover != true, !self.initialLockRequired,
                                !(self.phase != .active && self.lockSession?.preference.isEnabled == true)
                            else { return }
                            self.animator = nil
                            self.finishRemoval()
                        }
                    }
                    animator = removal
                    removal.startAnimation()
                }
            }
        }

        private func cancelRemoval() {
            generation &+= 1
            animator?.stopAnimation(true)
            animator = nil
            coverWindow?.layer.removeAllAnimations()
        }

        private func finishRemoval() {
            coverWindow?.isHidden = true
            coverWindow?.alpha = 1
            restoreAccessibility()
        }

        private func updateGeometry() {
            guard let sourceWindow, let scene, let coverWindow else { return }
            if coverWindow.frame != sourceWindow.frame { coverWindow.frame = sourceWindow.frame }
            coverWindow.overrideUserInterfaceStyle = presentation.appearance.userInterfaceStyle
            let highestLevel =
                scene.windows.filter { $0 !== coverWindow && !$0.isHidden }
                .map(\.windowLevel.rawValue).max() ?? sourceWindow.windowLevel.rawValue
            coverWindow.windowLevel = UIWindow.Level(rawValue: highestLevel + 1)
        }

        private func hideOtherWindowsFromAccessibility() {
            guard let scene else { return }
            for window in scene.windows where window !== coverWindow {
                if !hiddenWindows.contains(where: { $0.window === window }) {
                    hiddenWindows.append(
                        HiddenWindow(window: window, previousValue: window.accessibilityElementsHidden))
                }
                window.accessibilityElementsHidden = true
            }
        }

        private func restoreAccessibility() {
            for entry in hiddenWindows { entry.window?.accessibilityElementsHidden = entry.previousValue }
            hiddenWindows.removeAll()
        }
    }

    private extension PrivacyWindowCoordinator {
        func observeChanges(in scene: UIWindowScene) {
            observe(UIScene.willDeactivateNotification, in: scene, phase: .inactive)
            observe(UIScene.didEnterBackgroundNotification, in: scene, phase: .background)
            observe(UIScene.willEnterForegroundNotification, in: scene, phase: .inactive)
            observe(UIScene.didActivateNotification, in: scene, phase: .active)
            observers.append(
                NotificationCenter.default.addObserver(
                    forName: UIScene.didDisconnectNotification, object: scene, queue: .main
                ) { [weak self] _ in
                    MainActor.assumeIsolated {
                        self?.lockSession?.invalidateAccess()
                        self?.detach()
                    }
                })
            observers.append(
                NotificationCenter.default.addObserver(
                    forName: UIWindow.didBecomeVisibleNotification, object: nil, queue: .main
                ) { [weak self] notification in
                    let window = notification.object as? UIWindow
                    MainActor.assumeIsolated {
                        guard let self, let window,
                            window.windowScene === self.scene, window !== self.coverWindow,
                            self.coverWindow?.isHidden == false
                        else { return }
                        self.updateGeometry()
                        self.hideOtherWindowsFromAccessibility()
                    }
                })
            observers.append(
                NotificationCenter.default.addObserver(
                    forName: UIAccessibility.reduceMotionStatusDidChangeNotification, object: nil, queue: .main
                ) { [weak self] _ in
                    MainActor.assumeIsolated {
                        guard let self else { return }
                        self.reconcile(amountsHidden: self.state.amountsHidden)
                    }
                })
        }

        func updateLock(phase: ScenePhase) {
            switch phase {
            case .active: lockSession?.sceneDidActivate()
            case .background: lockSession?.sceneDidEnterBackground()
            default: lockSession?.sceneWillDeactivate()
            }
        }
    }

    /// Discovers only the window that contains AppShell, including a later move to another scene or size.
    private final class PrivacyWindowAnchorView: UIView {
        var windowChanged: ((UIWindow?) -> Void)?
        private var observesAppearance = false

        override func didMoveToWindow() {
            super.didMoveToWindow()
            if !observesAppearance {
                observesAppearance = true
                registerForTraitChanges([UITraitUserInterfaceStyle.self]) { (view: PrivacyWindowAnchorView, _) in
                    view.windowChanged?(view.window)
                }
            }
            windowChanged?(window)
        }

        override func layoutSubviews() {
            super.layoutSubviews()
            windowChanged?(window)
        }
    }

    private struct PrivacyWindowAnchor: UIViewRepresentable {
        let state: ShellState
        // This value invalidates the representable on model changes; native notifications read the model directly.
        let amountsHidden: Bool
        let lockSession: AppLockSession?
        let lockCovered: Bool
        let presentation: NativePrivacyPresentation
        func makeCoordinator() -> PrivacyWindowCoordinator {
            PrivacyWindowCoordinator(state: state, lockSession: lockSession)
        }

        func makeUIView(context: UIViewRepresentableContext<Self>) -> PrivacyWindowAnchorView {
            let view = PrivacyWindowAnchorView()
            view.isUserInteractionEnabled = false
            view.windowChanged = { [weak coordinator = context.coordinator] window in coordinator?.attach(to: window) }
            return view
        }

        func updateUIView(_ view: PrivacyWindowAnchorView, context: UIViewRepresentableContext<Self>) {
            context.coordinator.update(
                state: state, amountsHidden: amountsHidden, lockSession: lockSession,
                presentation: presentation)
            context.coordinator.attach(to: view.window)
        }

        static func dismantleUIView(_ view: PrivacyWindowAnchorView, coordinator: PrivacyWindowCoordinator) {
            view.windowChanged = nil
            coordinator.detach()
        }
    }

    private struct NativePrivacyGate: View {
        let lockSession: AppLockSession?
        let isActive: Bool
        let presentation: NativePrivacyPresentation

        var body: some View {
            Group {
                if isActive, let lockSession, lockSession.isLocked {
                    NativeLockView(session: lockSession)
                } else {
                    PrivacyCover()
                }
            }
            .environment(\.nativePalette, presentation.palette)
            .environment(\.locale, presentation.locale)
            .tint(ShellTint.color(for: presentation.palette))
        }
    }

    private struct PrivacyCoverModifier: ViewModifier {
        let state: ShellState
        @Environment(\.applicationLockSession) private var lockSession
        @Environment(\.nativeAppearanceMode) private var appearance
        @Environment(\.nativePalette) private var palette
        @Environment(\.locale) private var locale
        func body(content: Content) -> some View {
            content.frostOnUnlock(locked: lockSession?.isLocked == true).background {
                PrivacyWindowAnchor(
                    state: state, amountsHidden: state.amountsHidden, lockSession: lockSession,
                    lockCovered: lockSession?.shouldCover == true,
                    presentation: NativePrivacyPresentation(appearance: appearance, palette: palette, locale: locale)
                )
                .accessibilityHidden(true)
            }
        }
    }

    extension View {
        /// Supplies the optional authentication gate to the shell's single scene-local privacy window.
        public func applicationLock(_ session: AppLockSession) -> some View {
            environment(\.applicationLockSession, session)
        }

        /// Covers the entire anchored scene, including native presentations, while the scene is not active.
        public func privacyCover(state: ShellState) -> some View {
            modifier(PrivacyCoverModifier(state: state))
        }
    }
#endif
