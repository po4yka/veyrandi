#if os(iOS)
    public import SwiftUI
    import UIKit
    import VeyrandiCore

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
        private weak var sourceWindow: UIWindow?
        private weak var scene: UIWindowScene?
        private var coverWindow: UIWindow?
        private var phase: ScenePhase = .active
        private var observers: [any NSObjectProtocol] = []
        private var hiddenWindows: [HiddenWindow] = []
        private var animator: UIViewPropertyAnimator?
        private var generation: UInt = 0

        init(state: ShellState) {
            self.state = state
        }

        isolated deinit {
            detach()
        }

        func update(state: ShellState, amountsHidden: Bool) {
            self.state = state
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

            let host = UIHostingController(rootView: PrivacyCover())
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

        private func observeChanges(in scene: UIWindowScene) {
            observe(UIScene.willDeactivateNotification, in: scene, phase: .inactive)
            observe(UIScene.didEnterBackgroundNotification, in: scene, phase: .background)
            observe(UIScene.willEnterForegroundNotification, in: scene, phase: .inactive)
            observe(UIScene.didActivateNotification, in: scene, phase: .active)
            observers.append(
                NotificationCenter.default.addObserver(
                    forName: UIScene.didDisconnectNotification, object: scene, queue: .main
                ) { [weak self] _ in
                    MainActor.assumeIsolated { self?.detach() }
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

        func detach() {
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
                        // Read the model now: the SwiftUI update for a last-moment toggle may still be pending.
                        self.reconcile(amountsHidden: self.state.amountsHidden)
                    }
                })
        }

        private func reconcile(amountsHidden: Bool) {
            guard let coverWindow else { return }
            if PrivacyCoverPolicy.isCovered(phase: phase, amountsHidden: amountsHidden) {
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
                    let removal = UIViewPropertyAnimator(duration: duration, curve: .easeOut) {
                        coverWindow.alpha = 0
                    }
                    removal.addCompletion { [weak self, weak coverWindow] _ in
                        MainActor.assumeIsolated {
                            guard let self, self.generation == expectedGeneration,
                                self.coverWindow === coverWindow,
                                !PrivacyCoverPolicy.isCovered(
                                    phase: self.phase, amountsHidden: self.state.amountsHidden)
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
            coverWindow.overrideUserInterfaceStyle = sourceWindow.traitCollection.userInterfaceStyle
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

    /// Discovers only the window that contains AppShell, including a later move to another scene or size.
    private final class PrivacyWindowAnchorView: UIView {
        var windowChanged: ((UIWindow?) -> Void)?

        override func didMoveToWindow() {
            super.didMoveToWindow()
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
        func makeCoordinator() -> PrivacyWindowCoordinator {
            PrivacyWindowCoordinator(state: state)
        }

        func makeUIView(context: UIViewRepresentableContext<Self>) -> PrivacyWindowAnchorView {
            let view = PrivacyWindowAnchorView()
            view.isUserInteractionEnabled = false
            view.windowChanged = { [weak coordinator = context.coordinator] window in coordinator?.attach(to: window) }
            return view
        }

        func updateUIView(_ view: PrivacyWindowAnchorView, context: UIViewRepresentableContext<Self>) {
            context.coordinator.update(state: state, amountsHidden: amountsHidden)
            context.coordinator.attach(to: view.window)
        }

        static func dismantleUIView(_ view: PrivacyWindowAnchorView, coordinator: PrivacyWindowCoordinator) {
            view.windowChanged = nil
            coordinator.detach()
        }
    }

    private struct PrivacyCoverModifier: ViewModifier {
        let state: ShellState
        func body(content: Content) -> some View {
            content.background {
                PrivacyWindowAnchor(state: state, amountsHidden: state.amountsHidden)
                    .accessibilityHidden(true)
            }
        }
    }

    extension View {
        /// Covers the entire anchored scene, including native presentations, while the scene is not active.
        public func privacyCover(state: ShellState) -> some View {
            modifier(PrivacyCoverModifier(state: state))
        }
    }
#endif
