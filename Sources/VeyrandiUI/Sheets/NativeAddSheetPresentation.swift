#if os(iOS)
    import Foundation
    import SwiftUI
    import UIKit
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeAddSheetOptions: Equatable, Sendable {
        let largeOnly: Bool
        let preventsDismiss: Bool
    }

    extension View {
        func nativeAddSheet(
            isPresented: Binding<Bool>, initial: EntrySource? = nil,
            onDismiss: @escaping () -> Void = {}, onPresentationChange: @escaping (Bool) -> Void = { _ in }
        ) -> some View {
            background {
                NativeAddSheetPresentation(
                    isPresented: isPresented, initial: initial,
                    onDismiss: onDismiss, onPresentationChange: onPresentationChange
                )
            }
        }
    }

    private struct NativeAddSheetPresentation: UIViewControllerRepresentable {
        @Binding var isPresented: Bool
        let initial: EntrySource?
        let onDismiss: () -> Void
        let onPresentationChange: (Bool) -> Void
        @Environment(RouteDestination.self) private var routes
        @Environment(\.self) private var environment
        @Environment(NativeLedgerSession.self) private var ledger: NativeLedgerSession?
        @Environment(ShellState.self) private var shell
        @Environment(NativeRecordUndoNotice.self) private var recordNotice: NativeRecordUndoNotice?

        func makeUIViewController(context: UIViewControllerRepresentableContext<Self>) -> NativeAddSheetController {
            NativeAddSheetController()
        }

        func updateUIViewController(
            _ controller: NativeAddSheetController, context: UIViewControllerRepresentableContext<Self>
        ) {
            controller.request(
                isPresented: $isPresented, initial: initial,
                environment: NativeAddSheetEnvironment(
                    environment, ledger: ledger, shell: shell, routes: routes, recordNotice: recordNotice),
                onDismiss: onDismiss, onPresentationChange: onPresentationChange
            )
        }

        static func dismantleUIViewController(_ controller: NativeAddSheetController, coordinator: ()) {
            controller.removeMount()
        }
    }

    @MainActor
    private final class NativeAddSheetController: UIViewController, UIAdaptivePresentationControllerDelegate {
        private var binding: Binding<Bool>?
        private var environment: NativeAddSheetEnvironment?
        private var initial: EntrySource?
        private var onDismiss: () -> Void = {}
        private var onPresentationChange: (Bool) -> Void = { _ in }
        private var pending: Task<Void, Never>?
        private var host: UIHostingController<AnyView>?
        private var options: NativeAddSheetOptions?
        private var desired = false
        private var mounted = true
        private var presenting = false
        private var dismissing = false
        private var generation: UInt = 0
        private var token: UInt = 0
        private var presentedGeneration: UInt = 0
        private var dismissal: () -> Void = {}

        override func loadView() {
            let anchor = NativeAddSheetAnchor()
            anchor.backgroundColor = .clear
            anchor.isUserInteractionEnabled = false
            anchor.isAccessibilityElement = false
            anchor.windowChanged = { [weak self] in self?.schedule() }
            view = anchor
        }

        override func viewDidAppear(_ animated: Bool) {
            super.viewDidAppear(animated)
            schedule()
        }

        func request(
            isPresented: Binding<Bool>, initial: EntrySource?, environment: NativeAddSheetEnvironment,
            onDismiss: @escaping () -> Void, onPresentationChange: @escaping (Bool) -> Void
        ) {
            guard mounted else { return }
            binding = isPresented
            self.initial = initial
            self.environment = environment
            self.onDismiss = onDismiss
            self.onPresentationChange = onPresentationChange
            if desired != isPresented.wrappedValue {
                desired = isPresented.wrappedValue
                generation &+= 1
            }
            if let host { host.rootView = content(environment) }
            schedule()
        }

        private func schedule() {
            guard mounted else { return }
            pending?.cancel()
            pending = Task { @MainActor [weak self] in
                await Task.yield()
                guard !Task.isCancelled, let self, mounted else { return }
                pending = nil
                reconcile()
            }
        }

        private func reconcile() {
            guard mounted, !presenting, !dismissing else { return }
            if let host {
                if host.presentingViewController == nil {
                    finish(token)
                } else if !desired {
                    dismiss(host)
                }
            } else if desired, canPresent {
                presentAdd()
            }
        }

        private var canPresent: Bool {
            guard viewIfLoaded?.window != nil else { return false }
            var ancestor: UIViewController? = self
            while let controller = ancestor {
                guard controller.presentedViewController == nil else { return false }
                ancestor = controller.parent
            }
            return true
        }

        private func content(_ environment: NativeAddSheetEnvironment) -> AnyView {
            environment.content(
                AddSheet(
                    initial: initial, close: { [weak self] in self?.close() },
                    configurePresentation: { [weak self] in self?.configure($0) }
                )
            )
        }

        private func presentAdd() {
            guard let environment else { return }
            token &+= 1
            let currentToken = token
            presentedGeneration = generation
            dismissal = onDismiss
            let initialOptions = NativeAddSheetOptions(
                largeOnly: true, preventsDismiss: initial != nil
            )
            let controller = UIHostingController(rootView: content(environment))
            controller.modalPresentationStyle = .pageSheet
            host = controller
            options = nil
            configure(initialOptions)
            controller.presentationController?.delegate = self
            presenting = true
            onPresentationChange(true)
            present(controller, animated: true) { [weak self] in
                guard let self, mounted, token == currentToken else { return }
                presenting = false
                schedule()
            }
            if controller.presentingViewController == nil { finish(currentToken) }
        }

        private func configure(_ next: NativeAddSheetOptions) {
            guard mounted, let host, next != options else { return }
            let detentsChanged = options?.largeOnly != next.largeOnly
            options = next
            host.isModalInPresentation = next.preventsDismiss
            guard let sheet = host.sheetPresentationController else { return }
            sheet.prefersGrabberVisible = true
            sheet.prefersScrollingExpandsWhenScrolledToEdge = false
            if detentsChanged {
                let apply = {
                    sheet.detents = next.largeOnly ? [.large()] : [.medium(), .large()]
                    sheet.selectedDetentIdentifier = next.largeOnly ? .large : .medium
                }
                if presenting || host.presentingViewController == nil { apply() } else { sheet.animateChanges(apply) }
            }
        }

        private func close() {
            guard mounted else { return }
            if desired {
                desired = false
                generation &+= 1
                binding?.wrappedValue = false
            }
            schedule()
        }

        private func dismiss(_ controller: UIHostingController<AnyView>) {
            dismissing = true
            let currentToken = token
            controller.dismiss(animated: true) { [weak self] in self?.finish(currentToken) }
        }

        func presentationControllerDidDismiss(_ presentationController: UIPresentationController) {
            guard presentationController.presentedViewController === host else { return }
            finish(token)
        }

        private func finish(_ completedToken: UInt) {
            guard mounted, host != nil, completedToken == token else { return }
            host = nil
            options = nil
            presenting = false
            dismissing = false
            if generation == presentedGeneration, desired {
                desired = false
                generation &+= 1
                binding?.wrappedValue = false
            }
            let completed = dismissal
            dismissal = {}
            completed()
            onPresentationChange(false)
            schedule()
        }

        func removeMount() {
            mounted = false
            pending?.cancel()
            pending = nil
            let controller = host
            host = nil
            controller?.presentationController?.delegate = nil
            guard let controller else { return }
            if controller.presentingViewController != nil { controller.dismiss(animated: false) }
            let change = onPresentationChange
            Task { change(false) }
        }
    }

    @MainActor
    private struct NativeAddSheetEnvironment {
        let ledger: NativeLedgerSession?
        let routes: RouteDestination
        let shell: ShellState
        let locale: Locale
        let dynamicTypeSize: DynamicTypeSize
        let layoutDirection: LayoutDirection
        let hidden: Bool
        let palette: NativePalette
        let localBooks: NativeLocalBooksSession?
        let rootNotice: AnyView?
        let overview: NativeOverviewContentSession?
        let life: NativeLifeSession?
        let purchases: NativePurchaseSession?
        let currency: NativeCurrencySession?
        let referenceDate: Date?
        let capture: NativeCaptureServices?
        let selectedFiles: (any NativeSelectedFileReading & NativeSpreadsheetFiles)?
        let attachments: (any NativeAttachmentStore)?
        let attachmentsUnavailable: Bool
        let writable: Bool
        let lock: AppLockSession?
        let recordNotice: NativeRecordUndoNotice?

        init(
            _ values: EnvironmentValues, ledger: NativeLedgerSession?, shell: ShellState, routes: RouteDestination,
            recordNotice: NativeRecordUndoNotice?
        ) {
            self.recordNotice = recordNotice
            self.routes = routes
            self.ledger = ledger
            self.shell = shell
            locale = values.locale
            dynamicTypeSize = values.dynamicTypeSize
            layoutDirection = values.layoutDirection
            hidden = values.amountsHidden
            palette = values.nativePalette
            localBooks = values.nativeLocalBooksSession
            rootNotice = values.nativeRootNotice
            overview = values.nativeOverviewContentSession
            life = values.nativeLifeSession
            purchases = values.nativePurchases
            currency = values.nativeCurrencySession
            referenceDate = values.nativeOverviewReferenceDate
            capture = values.nativeCaptureServices
            selectedFiles = values.nativeSelectedFiles
            attachments = values.nativeAttachmentStore
            attachmentsUnavailable = values.nativeAttachmentsUnavailable
            writable = values.nativeBookWritable
            lock = values.applicationLockSession
        }

        func content(_ sheet: AddSheet) -> AnyView {
            AnyView(
                sheet.environment(ledger).environment(shell).environment(routes).environment(recordNotice)
                    .environment(\.locale, locale)
                    .environment(\.dynamicTypeSize, dynamicTypeSize)
                    .environment(\.layoutDirection, layoutDirection)
                    .environment(\.amountsHidden, hidden)
                    .environment(\.nativePalette, palette)
                    .environment(\.nativeLocalBooksSession, localBooks)
                    .environment(\.nativeRootNotice, rootNotice)
                    .environment(\.nativeOverviewContentSession, overview)
                    .environment(\.nativeLifeSession, life)
                    .environment(\.nativePurchases, purchases)
                    .environment(\.nativeCurrencySession, currency)
                    .environment(\.nativeOverviewReferenceDate, referenceDate)
                    .environment(\.nativeCaptureServices, capture)
                    .environment(\.nativeSelectedFiles, selectedFiles)
                    .environment(\.nativeAttachmentStore, attachments)
                    .environment(\.nativeAttachmentsUnavailable, attachmentsUnavailable)
                    .environment(\.nativeBookWritable, writable)
                    .environment(\.applicationLockSession, lock)
                    .tint(ShellTint.color(for: palette))
            )
        }
    }

    @MainActor
    private final class NativeAddSheetAnchor: UIView {
        var windowChanged: (() -> Void)?

        override func didMoveToWindow() {
            super.didMoveToWindow()
            windowChanged?()
        }
    }
#endif
