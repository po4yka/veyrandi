#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    enum NativePortfolioText {
        /// A fraction as a percent with the digits it states.
        static func percent(_ fraction: ExactDecimal, locale: Locale) -> String {
            (fraction.decimalValue * 100).formatted(.number.locale(locale).precision(.fractionLength(0...4))) + "%"
        }
        static func percent(_ fraction: ExactRational, locale: Locale) -> String {
            guard
                let value = try? fraction.multiplied(by: ExactRational(ExactDecimal("100")))
                    .quantized(using: .init(scale: 1)).value
            else { return "—" }
            return value.decimalValue.formatted(.number.locale(locale).precision(.fractionLength(0...1))) + "%"
        }
    }

    /// Current and target weights. Adjustment figures are estimates: this page moves no cash and places no trade.
    struct NativePortfolioReviewPage: View {
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(\.nativeOverviewValuationInstant) private var valuationInstant
        @Environment(\.nativeCurrencySession) private var currency
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @State private var editing = false

        private var query: NativeOverviewQuery? {
            let day = referenceDate ?? Date()
            guard let currency = currency?.value?.reportingCurrency,
                let period = OverviewPresentation.month(containing: day), let today = NativeFinancialDay.from(day),
                let query = try? NativeOverviewQuery(
                    period: period, today: today,
                    // 1 is Monday in the query; `Calendar` counts from Sunday.
                    firstWeekday: referenceDate == nil ? (locale.calendar.firstWeekday + 5) % 7 + 1 : 1,
                    reportingCurrency: currency,
                    rates: self.currency?.value?.activeRates ?? [], valuationInstant: valuationInstant ?? day,
                    timeZone: .current)
            else { return nil }
            return query
        }

        var body: some View {
            let query = query
            let review = query.flatMap { query in
                ledger.financialRead.flatMap { try? NativePortfolioReview.read($0, query: query) }
            }
            List {
                if let review, !review.lines.isEmpty {
                    Section {
                        LabeledContent {
                            OverviewAmount(money: review.total, estimated: review.isEstimated)
                        } label: {
                            Text.shell("Portfolio value")
                        }
                        .accessibilityElement(children: .combine)
                        .accessibilityIdentifier("native.portfolio.total")
                        stateText(review)
                    }
                    Section {
                        ForEach(review.lines, id: \.asset) { line in row(line, estimated: review.isEstimated) }
                    }
                    // The targets form shows the names and the target shares.
                    if !hidden {
                        Section {
                            Button {
                                editing = true
                            } label: {
                                Text.shell("Allocation targets")
                            }
                            .accessibilityIdentifier("native.portfolio.targets")
                        }
                    }
                } else {
                    Text.shell("Add a holding to compare it with a target.")
                        .accessibilityIdentifier("native.portfolio.empty")
                }
            }
            .navigationTitle(Text.shell("Portfolio review")).toolbarTitleDisplayMode(.inline)
            .accessibilityIdentifier("native.portfolio")
            .sheet(isPresented: $editing) {
                if let review, let query {
                    NativePortfolioTargetsForm(lines: review.lines, locale: locale, query: query)
                }
            }
        }

        @ViewBuilder private func stateText(_ review: NativePortfolioReview) -> some View {
            switch review.state {
            case .ready: EmptyView()
            case .missingPrices:
                Text.shell("Add the missing prices.")
                    .accessibilityIdentifier("native.portfolio.state.prices")
            case .zeroTotal: Text.shell("The portfolio value is zero, so it has no weights.")
            case .incompleteTargets where hidden: EmptyView()
            case .incompleteTargets:
                let total = NativePortfolioText.percent(review.targetTotal, locale: locale)
                Text.shell("Targets total \(total). Estimates need the whole portfolio.")
                    .accessibilityIdentifier("native.portfolio.state.targets")
            }
        }

        private func row(_ line: NativePortfolioReview.Line, estimated: Bool) -> some View {
            VStack(alignment: .leading, spacing: 6) {
                NativePositionRow(
                    name: hidden ? Localizer(locale: locale)("Investment holding") : line.name, amount: line.value,
                    isEstimated: estimated)
                if !hidden {
                    weight("Current", line.currentWeight.map { NativePortfolioText.percent($0, locale: locale) })
                    weight("Target", line.target.map { NativePortfolioText.percent($0, locale: locale) })
                    if let adjustment = line.adjustment {
                        LabeledContent {
                            OverviewAmount(money: adjustment, signed: true, estimated: true)
                        } label: {
                            Text.shell("Adjustment")
                        }
                        .font(.subheadline)
                    }
                }
            }
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("native.portfolio.row.\(line.asset.rawValue.uuidString)")
        }

        private func weight(_ key: LocalizedStringKey, _ value: String?) -> some View {
            LabeledContent {
                if let value {
                    Text(verbatim: value).monospacedDigit()
                } else {
                    Text(verbatim: "—").accessibilityLabel(Text.shell("Unavailable"))
                }
            } label: {
                Text.shell(key)
            }
            .font(.subheadline)
        }
    }

    /// Edits all targets in one command. Empty means no target for that asset.
    struct NativePortfolioTargetsForm: View {
        let lines: [NativePortfolioReview.Line]
        let locale: Locale
        let query: NativeOverviewQuery
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.dismiss) private var dismiss
        @Environment(\.nativePalette) private var palette
        @State private var texts: [EntityID<Asset>: String] = [:]
        @State private var operationID = UUID()
        @State private var pending: NativePortfolioTargetsPrepared?
        @State private var over = false
        @State private var busy = false
        @State private var failed = false
        @State private var unknown = false

        var body: some View {
            NavigationStack {
                stackContent
            }
            .interactiveDismissDisabled()
            .onAppear {
                for line in lines where texts[line.asset] == nil {
                    texts[line.asset] =
                        line.target.map { value in
                            (value.decimalValue * 100).formatted(
                                .number.locale(locale).precision(.fractionLength(0...4))
                            )
                            .replacingOccurrences(of: "\u{00A0}", with: "")
                        } ?? ""
                }
            }
        }

        @ViewBuilder private var stackContent: some View {
            Form {
                Section {
                    ForEach(lines, id: \.asset) { line in
                        LabeledContent {
                            TextField(
                                text: Binding(
                                    get: { texts[line.asset] ?? "" },
                                    set: {
                                        texts[line.asset] = $0; reset()
                                    })
                            ) {
                                Text.shell("Optional")
                            }
                            .keyboardType(.decimalPad).multilineTextAlignment(.trailing)
                            .disabled(pending != nil)
                            .accessibilityIdentifier("native.portfolio.target.\(line.asset.rawValue.uuidString)")
                            .accessibilityLabel(Text(verbatim: line.name))
                        } label: {
                            Text(verbatim: line.name)
                        }
                    }
                } header: {
                    Text.shell("Allocation target, percent")
                }
                if over { Text.shell("Targets total more than the whole portfolio.") }
                if pending != nil { Text.shell("Account balances stay unchanged.") }
                if failed { Text.shell(unknown ? "Save status is unknown" : "Changes were not saved") }
            }
            .navigationTitle(Text.shell("Allocation targets")).toolbarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button {
                        Task { await cancel() }
                    } label: {
                        Text.shell("Cancel")
                    }.disabled(busy || unknown)
                }
            }
            .safeAreaInset(edge: .bottom) {
                Button {
                    Task { await advance() }
                } label: {
                    Text.shell(pending != nil ? (unknown ? "Check save status" : "Save") : "Review")
                        .font(.headline.weight(.bold)).foregroundStyle(ShellTint.ink(for: palette))
                        .frame(maxWidth: .infinity, minHeight: 44)
                }
                .buttonStyle(.borderedProminent)
                .disabled(busy || ledger.isSaving || ledger.isLoading || targets == nil)
                .accessibilityIdentifier(pending == nil ? "native.portfolio.review" : "native.portfolio.save")
                .padding().background(.background)
            }

        }

        /// The typed targets as fractions, or nil while a field is invalid.
        private var targets: [EntityID<Asset>: ExactDecimal?]? {
            var result: [EntityID<Asset>: ExactDecimal?] = [:]
            for line in lines {
                let text = texts[line.asset] ?? ""
                if text.isEmpty { result.updateValue(nil, forKey: line.asset); continue }
                guard
                    let percent = try? NativeLocalizedDecimalInput.parse(
                        text, maximumFractionDigits: 4, localeIdentifier: locale.identifier),
                    let fraction = try? ExactDecimal("\(percent.decimalValue / 100)"), fraction <= .one
                else { return nil }
                result.updateValue(fraction, forKey: line.asset)
            }
            return result
        }

        private func reset() { over = false; failed = false }

        private func advance() async {
            guard !busy else { return }
            busy = true; defer { busy = false }
            if pending == nil {
                guard let targets, let read = ledger.financialRead else { return }
                do {
                    let prepared = try NativePortfolioTargetsPreparation.prepare(
                        .init(targets: targets, operationID: operationID, query: query), read: read,
                        deviceID: ledger.deviceID, at: Date())
                    guard
                        await ledger.retainReviewedCommand(
                            prepared.command, expectedBasis: prepared.expectedBasis, at: prepared.preparedAt) != nil
                    else { failed = true; return }
                    pending = prepared; failed = false
                } catch let error as DomainValidationError where error == .portfolioTargetsExceedTotal {
                    over = true
                } catch DomainValidationError.invalidValue("portfolio targets without change") {
                    dismiss()
                } catch {
                    failed = true
                }
                return
            }
            guard let pending else { return }
            if await ledger.commit(pending.command, expectedBasis: pending.expectedBasis, at: Date()) {
                dismiss()
            } else {
                failed = true; unknown = ledger.failure == .unknownOutcome
                // A review of an older read cannot save. Once the ledger confirms that it did not apply, the fields
                // come back with the input, so the person can review again.
                if !unknown,
                    case .discarded = await ledger.abandonReviewedCommand(
                        operationID: pending.command.identity.operationID,
                        payloadDigest: pending.command.identity.payloadDigest, expectedBasis: pending.expectedBasis)
                {
                    self.pending = nil
                }
            }
        }

        private func cancel() async {
            if let pending {
                let outcome = await ledger.abandonReviewedCommand(
                    operationID: pending.command.identity.operationID,
                    payloadDigest: pending.command.identity.payloadDigest, expectedBasis: pending.expectedBasis)
                if case .blocked = outcome { failed = true; unknown = true; return }
            }
            dismiss()
        }
    }
#endif
