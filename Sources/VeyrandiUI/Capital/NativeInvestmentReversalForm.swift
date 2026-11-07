#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeInvestmentReversalRoute: Identifiable {
        let id = UUID()
        let position: EntityID<AssetPosition>
        let trade: EntityID<Trade>
    }

    /// One reviewed reversal of an accepted trade. A retry reuses the operation ID of the retained review.
    struct NativeInvestmentReversalForm: View {
        enum Refusal { case unavailable, blocked }
        @Environment(\.nativeOverviewReferenceDate) var referenceDate
        @Environment(NativeLedgerSession.self) var ledger
        @Environment(\.dismiss) var dismiss
        @Environment(\.nativePalette) var palette
        let route: NativeInvestmentReversalRoute
        let locale: Locale
        @State var operationID = UUID()
        @State var reason = ""
        @State var reasonMissing = false
        @State var refusal: Refusal?
        @State var pending: NativeInvestmentReversalPrepared?
        @State var retained = false
        @State var busy = false
        @State var saved = false
        @State var failed = false
        @State var unknown = false
        @State var askDiscard = false
        @FocusState var reasonFocused: Bool
        @AccessibilityFocusState var noticeFocused: Bool

        var body: some View {
            NavigationStack {
                Group {
                    if saved { completion } else { editor }
                }
                .navigationTitle(Text.shell("Reverse trade")).toolbarTitleDisplayMode(.inline)
                .toolbar {
                    if !saved {
                        ToolbarItem(placement: .cancellationAction) {
                            Button {
                                if pending == nil && reason.isEmpty { dismiss() } else { askDiscard = true }
                            } label: {
                                Text.shell("Cancel")
                            }.disabled(busy || unknown)
                        }
                    }
                }
            }
            .interactiveDismissDisabled(!saved)
            .confirmationDialog(Text.shell("Discard these changes?"), isPresented: $askDiscard) {
                Button(role: .destructive) {
                    Task { await discard(close: true) }
                } label: {
                    Text.shell("Discard changes")
                }
            }
        }

        private var editor: some View {
            Form {
                if let pending {
                    NativeInvestmentReversalFacts(value: pending, locale: locale)
                } else {
                    Section {
                        TextField(text: $reason, axis: .vertical) {
                            Text.shell("Correction reason")
                        }
                        .focused($reasonFocused)
                        .onChange(of: reason) { _, value in
                            if value.count > 200 { reason = String(value.prefix(200)) }
                            reasonMissing = false
                        }
                        .accessibilityIdentifier("native.investment.reversal.reason")
                        if reasonMissing {
                            Text.shell("Enter a correction reason.")
                                .accessibilityIdentifier("native.investment.reversal.reasonMissing")
                        }
                    } header: {
                        Text.shell("Correction reason")
                    }
                }
                messages
            }
            .accessibilityIdentifier("native.investment.reversal.form")
            .safeAreaInset(edge: .bottom) { action }
        }

        @ViewBuilder private var messages: some View {
            switch refusal {
            case .unavailable: Text.shell("This entry is unavailable.")
            case .blocked: Text.shell("Reverse later trades first.")
            case nil: EmptyView()
            }
            if failed {
                Text.shell(unknown ? "Save status is unknown" : "Changes were not saved")
                if !unknown {
                    Button {
                        Task { await discard(close: false) }
                    } label: {
                        Text.shell("Review again")
                    }
                    .buttonStyle(.actionCapsule)
                }
            }
        }

        private var action: some View {
            Button(role: retained ? .destructive : nil) {
                Task { await advance() }
            } label: {
                Text.shell(retained ? (unknown ? "Check save status" : "Reverse trade") : "Review")
                    .font(.headline.weight(.bold)).foregroundStyle(retained ? .white : ShellTint.ink(for: palette))
                    .frame(maxWidth: .infinity, minHeight: 44)
            }
            .buttonStyle(.borderedProminent)
            .tint(retained ? .red : nil)
            .disabled(busy || ledger.isSaving || ledger.isLoading)
            .accessibilityIdentifier(
                retained ? "native.investment.reversal.confirm" : "native.investment.reversal.review"
            )
            .padding().background(.background)
        }

        private var completion: some View {
            Form {
                Text.shell("Trade reversed")
                    .accessibilityFocused($noticeFocused)
                    .accessibilityIdentifier("native.investment.reversal.saved")
                Button {
                    dismiss()
                } label: {
                    Text.shell("Done")
                }
                .accessibilityIdentifier("native.investment.reversal.done")
            }
            .onAppear { noticeFocused = true }
        }
    }

    extension NativeInvestmentReversalForm {
        func advance() async {
            guard !busy, !ledger.isSaving, !ledger.isLoading else { return }
            busy = true; defer { busy = false }
            if pending == nil {
                let trimmed = reason.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !trimmed.isEmpty else { reasonMissing = true; reasonFocused = true; return }
                guard let read = ledger.financialRead, let cutoff = NativeFinancialDay.current(referenceDate) else {
                    refusal = .unavailable; return
                }
                do {
                    pending = try NativeInvestmentReversalPreparation.prepare(
                        position: route.position, trade: route.trade, reason: trimmed, read: read,
                        deviceID: ledger.deviceID, operationID: operationID,
                        at: NativeFinancialDay.instant(referenceDate), cutoff: cutoff,
                        timeZoneIdentifier: TimeZone.current.identifier)
                    refusal = nil; failed = false; reasonFocused = false
                } catch let error as DomainValidationError where error == .investmentTradeUnavailable {
                    refusal = .unavailable; return
                } catch let error as DomainValidationError where error == .investmentReversalBlocked {
                    refusal = .blocked; return
                } catch {
                    failed = true; return
                }
            }
            guard let pending else { return }
            if !retained {
                retained =
                    await ledger.retainReviewedCommand(
                        pending.command, expectedBasis: pending.expectedBasis, at: pending.preparedAt) != nil
                failed = !retained
                return
            }
            saved = await ledger.commit(
                pending.command, expectedBasis: pending.expectedBasis, at: NativeFinancialDay.instant(referenceDate))
            failed = !saved; unknown = !saved && ledger.failure == .unknownOutcome
        }

        func discard(close: Bool) async {
            guard !busy else { return }
            if let pending {
                let outcome = await ledger.abandonReviewedCommand(
                    operationID: pending.command.identity.operationID,
                    payloadDigest: pending.command.identity.payloadDigest, expectedBasis: pending.expectedBasis)
                switch outcome {
                case .saved: saved = true; return
                case .blocked: failed = true; unknown = true; return
                case .discarded: self.pending = nil; retained = false; operationID = UUID()
                }
            }
            failed = false; unknown = false
            if close { dismiss() }
        }
    }
#endif
