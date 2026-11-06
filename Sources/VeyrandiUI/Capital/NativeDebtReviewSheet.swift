#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// A prepared command with its trusted basis. A retry reuses the same retained operation.
    struct NativeDebtReviewCommand {
        let command: LedgerCommand
        let expectedBasis: CalculationReadBasis
    }

    /// The shared path of a debt correction: fields, a reviewed preview, one save, and recovery of an unknown result.
    struct NativeDebtReviewSheet<Prepared, Fields: View, Review: View>: View {
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.dismiss) private var dismiss
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.nativePalette) private var palette
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        let title: LocalizedStringKey
        let saved: LocalizedStringKey
        let identifier: String
        let canReview: Bool
        let prepare: () throws -> Prepared
        let command: (Prepared) -> NativeDebtReviewCommand
        let refusal: (any Error) -> LocalizedStringKey?
        let onDiscard: () -> Void
        @ViewBuilder let fields: () -> Fields
        @ViewBuilder let review: (Prepared) -> Review
        /// The sheet owns the reviewed value, so its facts and its save always come from one preparation.
        @State private var prepared: Prepared?
        @State private var notice: LocalizedStringKey?
        @State private var confirmed = false
        @State private var busy = false
        @State private var done = false
        @State private var failed = false
        @State private var unknown = false
        @State private var askDiscard = false

        var body: some View {
            NavigationStack {
                Group {
                    if done { completion } else { editor }
                }
                .navigationTitle(Text.shell(title)).toolbarTitleDisplayMode(.inline)
                .toolbar {
                    if !done {
                        ToolbarItem(placement: .cancellationAction) {
                            Button {
                                askDiscard = true
                            } label: {
                                Text.shell("Cancel")
                            }
                            .disabled(busy || unknown)
                        }
                    }
                }
            }
            .interactiveDismissDisabled(!done)
            .confirmationDialog(Text.shell("Discard these changes?"), isPresented: $askDiscard) {
                Button(role: .destructive) {
                    Task { await discard(close: true) }
                } label: {
                    Text.shell("Discard changes")
                }
                Button(role: .cancel) {
                } label: {
                    Text.shell("Keep editing")
                }
            }
        }

        private var completion: some View {
            Form {
                Text.shell(saved).accessibilityIdentifier("\(identifier).saved")
                Button {
                    dismiss()
                } label: {
                    Text.shell("Done")
                }
                .buttonStyle(.actionCapsule).accessibilityIdentifier("\(identifier).done")
            }
        }

        private var editor: some View {
            Form {
                if let prepared {
                    review(prepared)
                    if hidden {
                        Toggle(isOn: $confirmed) { Text.shell("Confirm reviewed change") }
                            .disabled(busy || unknown).accessibilityIdentifier("\(identifier).confirm")
                    }
                } else {
                    fields()
                }
                if let notice {
                    Text.shell(notice).accessibilityIdentifier("\(identifier).notice")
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
            .scrollDismissesKeyboard(.interactively)
            .accessibilityIdentifier("\(identifier).form")
            .safeAreaInset(edge: .bottom) {
                Button {
                    Task { await advance() }
                } label: {
                    Text.shell(unknown ? "Check save status" : prepared == nil ? "Review" : "Save")
                        .font(.headline.weight(.bold)).foregroundStyle(ShellTint.ink(for: palette))
                        .frame(maxWidth: .infinity, minHeight: 44)
                }
                .buttonStyle(.borderedProminent)
                .disabled(
                    busy || ledger.isSaving || ledger.isLoading || (prepared == nil && !canReview)
                        || (prepared != nil && hidden && !confirmed)
                )
                .accessibilityIdentifier(prepared == nil ? "\(identifier).review" : "\(identifier).save")
                .padding().background(.background)
            }
        }

        private func advance() async {
            guard !busy, !ledger.isSaving, !ledger.isLoading else { return }
            busy = true; defer { busy = false }
            guard let prepared else {
                do {
                    notice = nil
                    self.prepared = try prepare()
                } catch {
                    notice = refusal(error) ?? "This entry is unavailable."
                }
                return
            }
            let pending = command(prepared)
            let accepted = await ledger.commit(
                pending.command, expectedBasis: pending.expectedBasis, at: NativeFinancialDay.instant(referenceDate))
            done = accepted; failed = !accepted; unknown = !accepted && ledger.failure == .unknownOutcome
        }

        private func discard(close: Bool) async {
            guard !busy else { return }
            if let prepared {
                let pending = command(prepared)
                let outcome = await ledger.abandonReviewedCommand(
                    operationID: pending.command.identity.operationID,
                    payloadDigest: pending.command.identity.payloadDigest, expectedBasis: pending.expectedBasis)
                switch outcome {
                case .saved: done = true; return
                case .blocked: failed = true; unknown = true; return
                case .discarded: self.prepared = nil
                }
            }
            failed = false; unknown = false; confirmed = false; notice = nil
            onDiscard()
            if close { dismiss() }
        }
    }

    /// A label and an exact amount. Hidden mode keeps the label and masks the amount.
    struct NativeDebtAmountRow: View {
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale
        let title: LocalizedStringKey
        let money: Money?
        var approximate = false
        var id = ""

        init(_ title: LocalizedStringKey, _ money: Money?, approximate: Bool = false, id: String = "") {
            self.title = title; self.money = money; self.approximate = approximate; self.id = id
        }

        /// A rounded exact value carries the approximate mark.
        init(_ title: LocalizedStringKey, exact value: ExactQuantity?, id: String = "") {
            let projected = value.flatMap { quantity -> QuantizedMoney? in
                guard case .money(let currency) = quantity.unit else { return nil }
                return try? MoneyCalculations.quantize(quantity, using: .init(scale: currency.minorUnits))
            }
            self.init(title, projected?.money, approximate: projected?.quantization.wasRounded ?? false, id: id)
        }

        var body: some View {
            LabeledContent {
                if hidden {
                    Text.shell("Amounts are hidden").foregroundStyle(Color.primary)
                } else if let money {
                    Text(verbatim: (approximate ? "≈ " : "") + Localizer(locale: locale).money(money))
                        .monospacedDigit().foregroundStyle(Color.primary)
                } else {
                    Text.shell("Unavailable").foregroundStyle(Color.primary)
                }
            } label: {
                Text.shell(title).foregroundStyle(Color.primary)
            }
            .accessibilityElement(children: .combine).accessibilityIdentifier(id)
        }
    }

    /// A money entry field that stays empty in hidden mode until the person types in it.
    struct NativeDebtMoneyField: View {
        @Environment(\.amountsHidden) private var hidden
        let title: LocalizedStringKey
        @Binding var text: String
        let id: String
        var focused: FocusState<String?>.Binding

        var body: some View {
            LabeledContent {
                TextField(
                    text: Binding(
                        get: { !hidden || focused.wrappedValue == id ? text : "" },
                        set: { value in
                            guard !hidden || focused.wrappedValue == id else { return }
                            text = value
                        })
                ) { Text.shell(hidden ? "Amounts are hidden" : title) }
                .keyboardType(.decimalPad).multilineTextAlignment(.trailing)
                .focused(focused, equals: id).accessibilityIdentifier(id)
            } label: {
                Text.shell(title)
            }
        }
    }
#endif
