#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication

    struct NativePlanningDraftLifecycle: ViewModifier {
        @Environment(NativeLedgerSession.self) private var ledger
        @Binding var recovery: NativePlanningDraftSession?
        let restoring: NativePlanningDraft?
        let input: NativePlanningDraftContent?
        let locale: Locale

        func body(content: Content) -> some View {
            content
                .task {
                    guard recovery == nil else { return }
                    let model = NativePlanningDraftSession(ledger: ledger)
                    recovery = model
                    if let restoring {
                        await model.resume(restoring)
                    } else if let input {
                        await model.start(content: input, locale: locale)
                    }
                }
                .onChange(of: input) { _, value in
                    if let value { recovery?.updateInput(value) }
                }
        }
    }

    struct NativePlanningPauseAction: ToolbarContent {
        let recovery: NativePlanningDraftSession?
        let busy: Bool
        let paused: () -> Void
        var body: some ToolbarContent {
            ToolbarItem(placement: .topBarLeading) {
                Button {
                    Task {
                        if await recovery?.pause() == true { paused() }
                    }
                } label: {
                    Text.shell("Save draft")
                }
                .disabled(busy || recovery?.canPause != true)
                .accessibilityIdentifier("native.planning.pause")
            }
        }
    }

    struct NativePlanningDraftFailure: View {
        let recovery: NativePlanningDraftSession?
        @ViewBuilder var body: some View {
            if let failure = recovery?.failure {
                Section {
                    switch failure {
                    case .storage:
                        if recovery?.saved == true {
                            Text.shell("Draft cleanup is unavailable. The confirmed changes remain saved.")
                        } else {
                            Text.shell("Draft could not be kept. Keep this form open and try again.")
                        }
                    case .changedSource:
                        Text.shell("The draft source changed. Open the current item to start a new review.")
                    case .unresolved:
                        Text.shell(
                            "This draft has an unresolved review. Check the original save status before changing it.")
                    }
                }
                .accessibilityIdentifier("native.planning.draft.failure")
            }
        }
    }

    extension View {
        func nativePlanningDraftLifecycle(
            recovery: Binding<NativePlanningDraftSession?>, restoring: NativePlanningDraft?,
            input: NativePlanningDraftContent?, locale: Locale
        ) -> some View {
            modifier(
                NativePlanningDraftLifecycle(recovery: recovery, restoring: restoring, input: input, locale: locale))
        }
    }
#endif
