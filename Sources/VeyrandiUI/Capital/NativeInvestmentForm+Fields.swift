#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    extension NativeInvestmentForm {
        var usesToolbarDone: Bool {
            focused != nil && (verticalSizeClass == .compact || textSize.isAccessibilitySize)
        }

        var usesToolbarSave: Bool {
            focused != nil && verticalSizeClass == .compact
        }

        var inputActions: NativeInvestmentInputActions<some View, some View> {
            NativeInvestmentInputActions(
                showsFooterDone: focused != nil && !usesToolbarDone, saveInToolbar: usesToolbarSave,
                doneIdentifier: "native.investment.inputDone", done: { focused = nil },
                regularSave: regularSave, compactSave: compactSave)
        }

        var regularSave: some View {
            Button {
                Task { await save() }
            } label: {
                Text.shell(unknown ? "Check save status" : "Save holding")
                    .font(Font.allo(.body, weight: .medium)).foregroundStyle(ShellTint.ink(for: palette))
            }
            .lumenPrimaryAction().controlSize(.large).frame(maxWidth: .infinity)
            .disabled(busy || ledger.isSaving || ledger.isLoading || (pending == nil && opening == nil))
            .accessibilityIdentifier("native.investment.save")
        }

        var compactSave: some View {
            Button {
                Task { await save() }
            } label: {
                Text.shell(unknown ? "Check save status" : "Save holding")
            }
            .frame(minWidth: 44, minHeight: 44).contentShape(Rectangle())
            .disabled(busy || ledger.isSaving || ledger.isLoading || (pending == nil && opening == nil))
            .accessibilityIdentifier("native.investment.save")
        }

        var completion: some View {
            LumenForm {
                Text.shell("Holding saved").accessibilityIdentifier("native.investment.saved")
                if let pending, ledger.book?.accepted(pending.command) == true {
                    acceptedSummary(pending)
                }
                Button {
                    dismiss()
                } label: {
                    Text.shell("Done")
                }
                .buttonStyle(.actionCapsule)
                .accessibilityIdentifier("native.investment.done")
            }
        }
        func acceptedSummary(_ pending: NativeInvestmentPrepared) -> some View {
            Group {
                Text(
                    verbatim: hidden
                        ? Localizer(locale: locale)("Investment holding")
                        : pending.asset.asset.definition.name)
                LabeledContent {
                    Text(verbatim: pending.holding.costCurrency.code).foregroundStyle(Lumen.secondaryInk)
                } label: {
                    Text.shell("Currency")
                }
                LabeledContent {
                    Text(
                        verbatim: hidden
                            ? Localizer(locale: locale)("Amounts are hidden")
                            : pending.holding.position.basis.quantity.decimalValue.formatted(
                                .number.locale(locale).precision(.fractionLength(0...38)))
                    ).foregroundStyle(Lumen.secondaryInk)
                } label: {
                    Text.shell("Quantity")
                }
                LabeledContent {
                    Text(
                        verbatim: hidden
                            ? Localizer(locale: locale)("Amounts are hidden")
                            : Localizer(locale: locale).ownershipPercent(pending.holding.position.basis.ownership)
                    ).foregroundStyle(Lumen.secondaryInk)
                } label: {
                    Text.shell("Your share")
                }
                LabeledContent {
                    if hidden {
                        Text.shell("Amounts are hidden")
                    } else if let cost = pending.holding.position.basis.cost {
                        Text(verbatim: Localizer(locale: locale).capitalAmount(cost))
                    } else {
                        Text.shell("Purchase cost unknown")
                    }
                } label: {
                    Text.shell("Paid for the whole holding")
                }
                acceptedPrice(pending)
            }
        }
        @ViewBuilder private func acceptedPrice(_ pending: NativeInvestmentPrepared) -> some View {
            if let price = pending.asset.quotes.first?.basis.unitPrice {
                LabeledContent {
                    if hidden {
                        Text.shell("Amounts are hidden")
                    } else {
                        Text(verbatim: Localizer(locale: locale).capitalAmount(price))
                    }
                } label: {
                    Text.shell("Current price of one unit")
                }
            }
        }
        func save() async {
            guard !busy, !ledger.isSaving, !ledger.isLoading, let read = ledger.financialRead else { return }
            busy = true; defer { busy = false }
            do {
                if pending == nil {
                    guard let opening else { return }
                    pending = try NativeInvestmentPreparation.prepare(
                        input, opening: opening, read: read, deviceID: ledger.deviceID, at: ledger.now())
                }
                guard let pending else { return }
                saved = await ledger.commit(pending.command, expectedBasis: pending.expectedBasis, at: ledger.now())
                failed = !saved; unknown = !saved && ledger.failure == .unknownOutcome
                focused = nil
            } catch { failed = true }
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
                case .discarded: self.pending = nil
                }
            }
            failed = false; unknown = false
            if close {
                dismiss()
            } else {
                let old = input
                input = .init(spaceID: old.spaceID, cutoff: old.cutoff)
                input.name = old.name; input.symbol = old.symbol; input.unitName = old.unitName
                input.kind = old.kind; input.quantityPrecision = old.quantityPrecision; input.currency = old.currency
                input.account = old.account; input.date = old.date; input.included = old.included
            }
        }
    }
#endif
