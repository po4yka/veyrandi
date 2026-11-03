#if os(iOS)
    import SwiftUI

    /// The status banner of the last budget write on Planning: the text, one 44 pt action, and a dismiss. It has no
    /// timer. VoiceOver hears the text and then lands on the action.
    struct NativeBudgetUndoBanner: View {
        let notice: NativeBudgetUndoNotice
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.locale) private var locale
        @AccessibilityFocusState private var actionFocused: Bool

        var body: some View {
            if let message = notice.message {
                HStack(spacing: 12) {
                    Text.shell(LocalizedStringKey(message.key))
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .accessibilityIdentifier("native.budget.notice")
                    if notice.canUndo || notice.canRetry {
                        Button {
                            Task { await notice.runUndo(ledger: ledger) }
                        } label: {
                            Text.shell(notice.canUndo ? "Undo" : "Retry").fontWeight(.semibold)
                                .frame(minWidth: 44, minHeight: 44).contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .disabled(notice.isUndoing || ledger.isSaving || ledger.isLoading)
                        .accessibilityFocused($actionFocused)
                        .accessibilityIdentifier(notice.canUndo ? "native.budget.undo" : "native.budget.undo.retry")
                    }
                    Button {
                        notice.clear()
                    } label: {
                        Image(systemName: "xmark").frame(minWidth: 44, minHeight: 44).contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .disabled(!notice.canClose)
                    .accessibilityLabel(Text.shell("Close"))
                    .accessibilityIdentifier("native.budget.notice.close")
                }
                .padding(.leading, 16).padding(.trailing, 4).padding(.vertical, 4)
                .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                .padding(.horizontal, 16).padding(.bottom, 8)
                .accessibilityElement(children: .contain)
                .task(id: notice.token) { announce(message) }
            }
        }

        private func announce(_ message: NativeBudgetUndoNotice.Message) {
            AccessibilityNotification.Announcement(Localizer(locale: locale)(String.LocalizationValue(message.key)))
                .post()
            if notice.canUndo || notice.canRetry { actionFocused = true }
        }
    }
#endif
