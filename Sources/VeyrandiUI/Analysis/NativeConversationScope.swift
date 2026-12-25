#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeCardScopeLabel: View {
        let period: NativeSpendingRequest.Period
        let current: FinancialDateRange
        let previous: FinancialDateRange?
        let accounts: Int
        @Environment(\.locale) private var locale

        var body: some View {
            VStack(alignment: .leading, spacing: 4) {
                switch period {
                case .weeks: Text.shell("Week over week")
                case .work: Text.shell("Work equivalent")
                case .subscriptionYear: Text.shell("Next 12 months")
                default: EmptyView()
                }
                Group {
                    if let previous { Text(verbatim: OverviewPresentation.period(previous, locale: locale)) }
                    Text(verbatim: OverviewPresentation.period(current, locale: locale))
                    if let work = period.workComparison {
                        Text.shell(work.pay == .gross ? "Gross pay" : "Net pay")
                    } else if period.isForecast {
                        Text.shell("Subscriptions a year")
                    } else {
                        Text.shell("Accounts: \(accounts)")
                    }
                    if case .weeks(_, false, _) = period { Text.shell("Without imported history") }
                }
                .font(Font.allo(.subheadline)).foregroundStyle(Lumen.secondaryInk)
            }
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityElement(children: .combine)
        }
    }

    struct NativeConversationScopeSheet: View {
        @Binding var units: Set<EntityID<AccountUnit>>
        @Binding var period: NativeSpendingPeriodChoice
        @Binding var start: Date
        @Binding var domains: Set<NativeConversationDomain>
        @Binding var cardScope: ShellAIScopeRequest?
        let disclosure: NativeAnalysisAccountDisclosure?
        @Environment(\.nativeCurrencySession) private var currencySession
        @Environment(\.dismiss) private var dismiss
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(ShellState.self) private var shell
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale

        var body: some View {
            NavigationStack {
                LumenForm {
                    Section {
                        if let card = cardScope {
                            NativeCardScopeLabel(
                                period: card.spending.period, current: card.current, previous: card.previous,
                                accounts: units.count)
                            Button {
                                cardScope = nil
                                domains = []
                            } label: {
                                Text.shell("Choose period")
                            }
                            .buttonStyle(.actionCapsule)
                        } else {
                            NativeSpendingPeriodPicker(choice: $period, start: $start, cutoff: ledger.now())
                        }
                    }
                    spaceSection
                    if cardScope?.spending.period.requiresAccounts != false { accountsSection }
                    if cardScope == nil { dataSection }
                }
                .lumenSheetTitle("Data scope")
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button {
                            dismiss()
                        } label: {
                            Text.shell("Done")
                        }
                        .accessibilityIdentifier("native.analysis.scope.done")
                    }
                }
            }
        }

        private var accountsSection: some View {
            Section {
                if let read = ledger.financialRead {
                    let eligible = NativeAnalysisAccountDisclosure.eligibleUnits(
                        in: read, includingArchived: cardScope?.spending.period.includesHistoricalAccounts == true)
                    ForEach(eligible, id: \.id) { unit in
                        Toggle(isOn: selection(unit.id)) {
                            VStack(alignment: .leading) {
                                Text(
                                    verbatim: NativeAnalysisAccountPresentation.name(
                                        read.ledger.accounts.first(where: { $0.id == unit.account.id })?.name
                                            ?? "", hidden: hidden, locale: locale))
                                Text(verbatim: unit.currency.code).font(Font.allo(.footnote))
                                    .foregroundStyle(Color.primary)
                            }
                        }
                        .accessibilityIdentifier("native.analysis.unit.\(unit.id.rawValue)")
                        .disabled(disclosure?.requiresReveal([unit.id]) ?? true)
                    }
                }
            } header: {
                Text.shell("Accounts")
            } footer: {
                if units.isEmpty { Text.shell("Choose at least one account.") }
            }
        }

        private var spaceSection: some View {
            Section {
                Toggle(isOn: .constant(true)) { Text(verbatim: shell.space.name) }
                    .disabled(true)
                    .accessibilityIdentifier("native.analysis.space.open")
            } header: {
                Text.shell("Space")
            } footer: {
                Text.shell("Other spaces are not read.")
            }
        }

        private var dataSection: some View {
            Section {
                Toggle(isOn: .constant(true)) { Text.shell("Records") }
                    .disabled(true)
                    .accessibilityIdentifier("native.analysis.domain.records")
                ForEach(NativeConversationDomain.allCases, id: \.self) { domain in
                    Toggle(isOn: domainBinding(domain)) {
                        VStack(alignment: .leading) {
                            Text.shell(domain.titleKey)
                            if let read = ledger.financialRead, let cutoff = NativeAnalysisConsent.day(ledger.now()) {
                                Text.shell(domain.countKey(domain.count(read: read, cutoff: cutoff, rates: rates)))
                                    .font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
                            }
                        }
                    }
                    .accessibilityIdentifier("native.analysis.domain.\(domain.rawValue)")
                }
            } header: {
                Text.shell("Data")
            } footer: {
                Text.shell("Notes, attachments and locations are not sent.")
            }
        }

        private var rates: [ExchangeRateBasis] { currencySession?.value?.activeRates ?? [] }

        private func domainBinding(_ domain: NativeConversationDomain) -> Binding<Bool> {
            .init(
                get: { domains.contains(domain) },
                set: { isOn in if isOn { domains.insert(domain) } else { domains.remove(domain) } })
        }

        private func selection(_ id: EntityID<AccountUnit>) -> Binding<Bool> {
            .init(
                get: { units.contains(id) },
                set: { selected in if selected { units.insert(id) } else { units.remove(id) } })
        }
    }

    extension NativeConversationDomain {
        var titleKey: LocalizedStringKey {
            switch self {
            case .budgets: "Budgets"
            case .subscriptions: "Subscriptions"
            case .planned: "Planned payments"
            }
        }

        func countKey(_ count: Int) -> LocalizedStringKey {
            switch self {
            case .budgets: "\(count) budgets"
            case .subscriptions: "\(count) subscriptions"
            case .planned: "\(count) planned payments"
            }
        }
    }

    struct NativeConversationRequestReview: View {
        @Environment(\.locale) private var locale
        @Environment(\.nativeAISettingsSession) private var settings
        @Environment(\.amountsHidden) private var hidden
        let prepared: NativeAnalysisPrepared
        let pricing: NativeAIPricing?
        let send: () -> Void
        let cancel: () -> Void

        private var accountNames: [String] {
            prepared.conversation.accounts.map {
                NativeAnalysisAccountPresentation.name($0.name, hidden: hidden, locale: locale)
            }
        }

        var body: some View {
            NavigationStack {
                LumenForm {
                    Section {
                        NativeConversationQuestionText(question: prepared.request.conversation.question)
                    } header: {
                        Text.shell("Question")
                    }
                    sentSection
                    Section {
                        Text.shell("Notes, attachments, locations and other spaces")
                    } header: {
                        Text.shell("Not sent")
                    }
                    recipientSection
                }
                .lumenSheetTitle("Review request")
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button(action: cancel) { Text.shell("Cancel") }
                            .accessibilityIdentifier("native.analysis.review.cancel")
                    }
                    ToolbarItem(placement: .confirmationAction) {
                        Button(action: send) { Text.shell("Send") }
                            .accessibilityIdentifier("native.analysis.review.send")
                    }
                }
            }
            .interactiveDismissDisabled()
            .task { if prepared.model.provider == .chatGPTPlan { await settings?.loadPlanAccount() } }
            .accessibilityIdentifier("native.analysis.prepared")
        }

        @ViewBuilder private var recipientSection: some View {
            if let provider = prepared.model.provider {
                Section {
                    LabeledContent {
                        Text(verbatim: provider.recipientName + " · " + prepared.model.modelID).foregroundStyle(
                            Lumen.secondaryInk)
                    } label: {
                        Text.shell("Recipient")
                    }
                    if provider == .openRouter {
                        Text.shell(NativeAIRetention.forwarding)
                            .font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
                    }
                    LabeledContent {
                        Text.shell(provider == .chatGPTPlan ? "Your ChatGPT plan" : "Your own account")
                            .foregroundStyle(Lumen.secondaryInk)
                    } label: {
                        Text.shell("Paid by")
                    }
                    if provider == .chatGPTPlan, let account = settings?.planAccount,
                        account.handle == prepared.model.keyHandle
                    {
                        LabeledContent {
                            Text(verbatim: account.label).privacySensitive()
                        } label: {
                            Text.shell("ChatGPT account")
                        }
                    }
                    if provider != .chatGPTPlan {
                        NativeAIEstimateText(
                            pricing: pricing, inputBytes: prepared.conversationInput.estimateBytes ?? 0)
                    }
                } header: {
                    Text.shell("Where it goes")
                }
            }
        }

        @ViewBuilder private var cardDetails: some View {
            NativeCardScopeLabel(
                period: prepared.request.spending.period, current: prepared.spending.window.current,
                previous: prepared.spending.window.previous, accounts: prepared.request.selectedUnits.count)
            if let work = prepared.request.spending.period.workComparison {
                NativeAnalysisWorkDetails(work: work)
            } else {
                if let forecast = prepared.spending.forecast {
                    Text.shell("\(forecast.subscriptions) subscriptions")
                    if forecast.excluded > 0 {
                        LabeledContent {
                            Text(forecast.excluded, format: .number).monospacedDigit()
                        } label: {
                            Text.shell("In another currency")
                        }
                    }
                }
                NativeAnalysisCardValues(prepared: prepared)
            }
        }

        private var sentSection: some View {
            Section {
                if prepared.request.spending.period.isCard {
                    cardDetails
                } else {
                    NativeCardScopeLabel(
                        period: prepared.request.spending.period, current: prepared.spending.window.current,
                        previous: prepared.spending.window.previous, accounts: prepared.request.selectedUnits.count)
                    LabeledContent {
                        let domainKinds = NativeConversationDomain.allCases.reduce(into: Set()) {
                            $0.formUnion($1.kinds)
                        }
                        Text(prepared.conversationValues.count { !domainKinds.contains($0.kind) }, format: .number)
                            .monospacedDigit()
                    } label: {
                        Text.shell("Account balances and spending by category")
                    }
                    LabeledContent {
                        Text(prepared.conversation.records.count, format: .number).monospacedDigit().foregroundStyle(
                            Lumen.secondaryInk)
                    } label: {
                        Text.shell("Records: date, amount, category, tags, account and payee or payer")
                    }
                    names("Category names", prepared.conversation.categories.map(\.name), id: "categories")
                    names("Account names", accountNames, id: "accounts")
                    names("Tag names", prepared.conversation.tags.map(\.name), id: "tags")
                    names(
                        "Budgets: limit and spending", prepared.conversation.budgets.map(\.name), id: "budgets")
                    names(
                        "Subscriptions: next charge", prepared.conversation.subscriptions.map(\.name),
                        id: "subscriptions")
                    names(
                        "Planned payments: next payment", prepared.conversation.planned.map(\.name), id: "planned")
                }
                LabeledContent {
                    Text(prepared.conversation.thread.count, format: .number).monospacedDigit().foregroundStyle(
                        Lumen.secondaryInk)
                } label: {
                    Text.shell("Earlier turns of this thread")
                }
                .accessibilityIdentifier("native.analysis.review.thread")
            } header: {
                Text.shell("Sent")
            }
        }

        @ViewBuilder private func names(_ title: LocalizedStringKey, _ names: [String], id: String) -> some View {
            if !names.isEmpty {
                VStack(alignment: .leading, spacing: 4) {
                    Text.shell(title)
                    Text(verbatim: names.map { NativeNameMask.name($0, hidden: hidden) }.listed(in: locale))
                        .font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
                }
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("native.analysis.review.\(id)")
            }
        }
    }
#endif
