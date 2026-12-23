#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiPresentation

    extension NativeEntryForm {
        @ViewBuilder var transferDestination: some View {
            if let draft = entry.draft, draft.kind == .transfer {
                accountPicker("To account", selection: \.destination, identifier: "native.entry.destination")
                    .listRowInsets(.vertical, quickRowInset)
                previousAccount(destination: true)
                if draft.source != nil, draft.source == draft.destination {
                    Text.shell("Choose two different accounts.").font(Font.allo(.footnote))
                        .accessibilityIdentifier("native.entry.sameAccount")
                } else if !hidden, let source = unit(draft.source), let destination = unit(draft.destination) {
                    NativeEntryTransferThread(from: accountUnitLabel(source), to: accountUnitLabel(destination))
                }
            }
        }

        @ViewBuilder var transferAmounts: some View {
            if entry.draft?.kind == .transfer {
                if crossCurrency {
                    amountField("Received amount", keyPath: \.receivedText, identifier: "native.entry.received")
                    if !hidden, let issue = entry.receivedIssue {
                        Text.shell(message(issue)).font(Font.allo(.footnote)).foregroundStyle(Color.primary)
                            .accessibilityIdentifier("native.entry.received.error")
                    }
                    if !hidden, let amounts = parsedAmounts, let rate = amounts.rate, let received = amounts.received {
                        NativeEntryTransferRate(basis: rate, sent: amounts.amount, received: received)
                    }
                }
                amountField("Fee", keyPath: \.feeText, identifier: "native.entry.fee")
                previousFee
            }
        }

        private func message(_ issue: NativeEntryReceivedIssue) -> LocalizedStringKey {
            switch issue {
            case .unreadable: "Check the amount for the selected currency."
            case .notPositive: "Enter an amount greater than zero."
            case .noRate: "No rate fits these two amounts. Check them."
            }
        }
    }
#endif
