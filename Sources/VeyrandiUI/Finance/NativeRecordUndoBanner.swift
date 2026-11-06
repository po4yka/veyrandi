#if os(iOS)
    import SwiftUI

    /// The status banner of the last record write, above the tab bar of every stack. It has no timer. VoiceOver hears
    /// the text and then lands on the action.
    struct NativeRecordUndoBanner: View {
        @Environment(NativeRecordUndoNotice.self) private var notice: NativeRecordUndoNotice?
        @Environment(NativeLedgerSession.self) private var ledger: NativeLedgerSession?
        @Environment(\.locale) private var locale
        @AccessibilityFocusState private var actionFocused: Bool

        var body: some View {
            if let notice, let ledger, let message = notice.message {
                HStack(spacing: 12) {
                    Text.shell(LocalizedStringKey(message.key))
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .accessibilityIdentifier("native.record.notice")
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
                        .accessibilityIdentifier("native.record.undo")
                    }
                    Button {
                        notice.clear()
                    } label: {
                        Image(systemName: "xmark").frame(minWidth: 44, minHeight: 44).contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .disabled(!notice.canClose)
                    .accessibilityLabel(Text.shell("Close"))
                    .accessibilityIdentifier("native.record.notice.close")
                }
                .padding(.leading, 16).padding(.trailing, 4).padding(.vertical, 4)
                .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                .padding(.horizontal, 16).padding(.bottom, 8)
                .accessibilityElement(children: .contain)
                .task(id: notice.token) {
                    AccessibilityNotification.Announcement(
                        Localizer(locale: locale)(String.LocalizationValue(message.key))
                    )
                    .post()
                    if notice.canUndo || notice.canRetry { actionFocused = true }
                }
            }
        }
    }
#endif
