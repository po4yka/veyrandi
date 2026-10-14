#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeInvestmentPriceForm: View {
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.dismiss) private var dismiss
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.nativePalette) private var palette
        private let locale: Locale
        @State var input: NativeInvestmentPriceInput
        @State private var priceText: String
        @State private var pending: NativeInvestmentPricePrepared?
        @State private var busy = false
        @State private var saved = false
        @State private var failed = false
        @State private var unknown = false
        @State private var askDiscard = false
        @State private var typed = false
        @FocusState private var focused: Bool

        init(input: NativeInvestmentPriceInput, original: PriceObservation?, locale: Locale) {
            _input = State(initialValue: input); self.locale = locale
            _priceText = State(
                initialValue: original?.basis.unitPrice.amount.decimalValue.formatted(
                    .number.locale(locale).precision(.fractionLength(0...128))) ?? "")
        }
        var body: some View {
            NavigationStack {
                Group { if saved { completion } else if let pending { review(pending) } else { editor } }
                    .navigationTitle(Text.shell("Manual unit price")).toolbarTitleDisplayMode(.inline)
                    .toolbar {
                        if !saved {
                            ToolbarItem(placement: .cancellationAction) {
                                Button {
                                    askDiscard = true
                                } label: {
                                    Text.shell("Cancel")
                                }.disabled(busy || unknown)
                            }
                            ToolbarItemGroup(placement: .keyboard) {
                                Spacer()
                                Button {
                                    focused = false
                                } label: {
                                    Text.shell("Done")
                                }
                            }
                        }
                    }
            }
            .interactiveDismissDisabled(!saved)
            .onChange(of: focused) { _, _ in typed = false }
            .onChange(of: hidden) { _, _ in
                focused = false; typed = false
            }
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
        private var editor: some View {
            Form {
                Section {
                    Text(
                        verbatim: hidden
                            ? String(localized: "Investment holding", bundle: .module)
                            : input.source.asset.definition.name)
                    Picker(selection: currency) {
                        Text.shell("Choose currency").tag(Optional<String>.none)
                        NativeCurrencyOptions(identifier: "native.investment.price.currency")
                    } label: {
                        Text.shell("Price currency")
                    }
                    .accessibilityIdentifier("native.investment.price.currency")
                    LabeledContent {
                        TextField(text: priceBinding) { Text.shell(hidden ? "Amounts are hidden" : "Value") }
                            .keyboardType(.decimalPad).focused($focused).accessibilityIdentifier(
                                "native.investment.price.amount"
                            )
                            .accessibilityLabel(Text.shell("Unit price"))
                    } label: {
                        Text.shell("Unit price")
                    }
                    DatePicker(selection: dated, displayedComponents: .date) { Text.shell("Price date") }
                    Text.shell("Saving a price does not change quantity or account cash.").font(.footnote)
                }
                .disabled(busy)
                if failed { Text.shell("Changes were not saved") }
            }
            .safeAreaInset(edge: .bottom) {
                Button {
                    prepare()
                } label: {
                    Text.shell("Review price").font(.headline.weight(.bold)).foregroundStyle(
                        ShellTint.ink(for: palette))
                }
                .buttonStyle(.borderedProminent).controlSize(.large).frame(maxWidth: .infinity).padding()
                .disabled(busy || price == nil).accessibilityIdentifier("native.investment.price.review")
            }
        }
        private func review(_ pending: NativeInvestmentPricePrepared) -> some View {
            Form {
                Text(
                    verbatim: hidden
                        ? String(localized: "Investment holding", bundle: .module) : pending.owner.asset.definition.name
                )
                LabeledContent {
                    if hidden {
                        Text.shell("Amounts are hidden")
                    } else {
                        Text(verbatim: Localizer(locale: locale).capitalAmount(pending.quote.basis.unitPrice))
                    }
                } label: {
                    Text.shell("Unit price")
                }
                .accessibilityElement(children: .combine).accessibilityIdentifier(
                    "native.investment.price.review.amount")
                LabeledContent {
                    Text(verbatim: pending.quote.basis.unitPrice.currency.code)
                } label: {
                    Text.shell("Price currency")
                }
                if let date = NativeFinancialDay.display(pending.quote.basis.financialDate) {
                    LabeledContent {
                        Text(date, style: .date)
                    } label: {
                        Text.shell("Price date")
                    }
                }
                Text.shell("Manual price")
                Text.shell("Saving a price does not change quantity or account cash.").font(.footnote)
                if failed { Text.shell(unknown ? "Save status is unknown" : "Changes were not saved") }
                if !unknown {
                    Button {
                        Task { await discard(close: false) }
                    } label: {
                        Text.shell("Review again")
                    }.buttonStyle(.actionCapsule).disabled(busy)
                }
            }
            .safeAreaInset(edge: .bottom) {
                Button {
                    Task { await save(pending) }
                } label: {
                    Text.shell(unknown ? "Check save status" : "Save price").font(.headline.weight(.bold))
                        .foregroundStyle(ShellTint.ink(for: palette))
                }
                .buttonStyle(.borderedProminent).controlSize(.large).frame(maxWidth: .infinity).padding()
                .disabled(busy || ledger.isSaving || ledger.isLoading).accessibilityIdentifier(
                    "native.investment.price.save")
            }
        }
        private var price: Money? {
            guard let currency = input.currency,
                let value = try? NativeLocalizedDecimalInput.parse(
                    priceText, maximumFractionDigits: 128, localeIdentifier: locale.identifier)
            else { return nil }
            return Money(value, currency: currency)
        }
        private var priceBinding: Binding<String> {
            .init(
                get: { hidden && !(focused && typed) ? "" : priceText },
                set: {
                    priceText = $0; typed = true
                })
        }
        private var currency: Binding<String?> {
            .init(get: { input.currency?.code }, set: { input.currency = $0.flatMap { try? Currency(code: $0) } })
        }
        private var dated: Binding<Date> {
            .init(
                get: { NativeFinancialDay.display(input.date) ?? Date() },
                set: { if let date = NativeFinancialDay.from($0) { input.date = date } })
        }
        private var completion: some View {
            Form {
                Text.shell("Price saved").accessibilityIdentifier("native.investment.price.saved")
                Button {
                    dismiss()
                } label: {
                    Text.shell("Done")
                }
                .buttonStyle(.actionCapsule)
                .accessibilityIdentifier("native.investment.price.done")
            }
        }
    }
    extension NativeInvestmentPriceForm {
        private func prepare() {
            guard !busy, let price, let read = ledger.financialRead else { return }
            do {
                pending = try NativeInvestmentPricePreparation.prepare(
                    input, price: price, read: read, deviceID: ledger.deviceID, at: Date())
                failed = false; focused = false
            } catch { failed = true }
        }
        private func save(_ pending: NativeInvestmentPricePrepared) async {
            guard !busy else { return }
            busy = true; defer { busy = false }
            saved = await ledger.commit(pending.command, expectedBasis: pending.expectedBasis, at: Date())
            failed = !saved; unknown = !saved && ledger.failure == .unknownOutcome
        }
        private func rebuildReview() {
            guard let source = ledger.book?.capital.assets.first(where: { $0.asset.id == input.source.asset.id }),
                let cutoff = NativeFinancialDay.current(),
                var fresh = try? NativeInvestmentPriceInput(
                    source: source, cutoff: cutoff, editing: source.quotes.first { $0.id == input.quoteID })
            else { failed = true; return }
            fresh.currency = input.currency; fresh.date = input.date; input = fresh
        }
        private func discard(close: Bool) async {
            guard !busy else { return }
            if let pending {
                let outcome = await ledger.abandonReviewedCommand(
                    operationID: pending.command.identity.operationID,
                    payloadDigest: pending.command.identity.payloadDigest, expectedBasis: pending.expectedBasis)
                switch outcome {
                case .saved: saved = true; return
                case .blocked: failed = true; unknown = true; return
                case .discarded: self.pending = nil
                }
            }
            failed = false; unknown = false
            if close {
                dismiss()
            } else {
                rebuildReview()
            }
        }
    }
#endif
