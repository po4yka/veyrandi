#if os(iOS)
    import SwiftUI
    import VeyrandiCore

    extension EnvironmentValues {
        @Entry var nativeRecordUndoBannerHeight: CGFloat = 0
    }

    struct NativeRecordUndoBanner: View {
        @Environment(NativeRecordUndoNotice.self) private var notice: NativeRecordUndoNotice?
        @Environment(NativeLedgerSession.self) private var ledger: NativeLedgerSession?
        @Environment(ShellState.self) private var shell: ShellState?
        @Environment(\.locale) private var locale
        @AccessibilityFocusState private var actionFocused: Bool

        var body: some View {
            if let notice, let ledger, let message = notice.message {
                HStack(spacing: 12) {
                    Group {
                        if let id = notice.savedRecord, shell?.selection != .transactions,
                            let event = ledger.book?.eventRows.first(where: {
                                $0.id == id && $0.metadata.state.isActive
                            })
                        {
                            NativeRecordSavedRow(event: event)
                        } else {
                            Text.shell(LocalizedStringKey(message.key))
                        }
                    }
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
                .lumenFloating(cornerRadius: 16)
                .padding(.horizontal, 16).padding(.bottom, 8)
                .accessibilityElement(children: .contain)
                .task(id: notice.token) {
                    if notice.claimAnnouncement() {
                        AccessibilityNotification.Announcement(
                            Localizer(locale: locale)(String.LocalizationValue(message.key))
                        )
                        .post()
                    }
                    if notice.canUndo || notice.canRetry { actionFocused = true }
                }
            }
        }
    }
#endif
