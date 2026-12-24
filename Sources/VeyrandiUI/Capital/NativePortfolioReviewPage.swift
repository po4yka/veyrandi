#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativePortfolioReviewPage: View {
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(\.nativeOverviewValuationInstant) private var valuationInstant
        @Environment(\.nativeCurrencySession) private var currency
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @Environment(\.dynamicTypeSize) private var textSize
        @Environment(\.nativePalette) private var palette
        @State private var editing = false
        @State private var adding = false
        @State private var shares: [NativeAllocationShare] = []
        @State private var selection: EntityID<Asset>?

        private var query: NativeOverviewQuery? {
            let day = ledger.instant(referenceDate)
            guard let currency = currency?.value?.reportingCurrency,
                let period = OverviewPresentation.month(containing: day), let today = NativeFinancialDay.from(day),
                let query = NativeOverviewQuery.value(
                    period: period, today: today,
                    firstWeekday: referenceDate == nil ? (locale.calendar.firstWeekday + 5) % 7 + 1 : 1,
                    reportingCurrency: currency,
                    valuation: .init(
                        rates: self.currency?.value?.activeRates ?? [], instant: valuationInstant ?? day,
                        timeZone: .current))
            else { return nil }
            return query
        }

        var body: some View {
            let query = query
            let review = query.flatMap { query in
                ledger.financialRead.flatMap { NativePortfolioReview.value($0, query: query) }
            }
            let lines = (hidden ? review?.lines : review?.ranked) ?? []
            LumenList {
                if let review, !lines.isEmpty {
                    Section {
                        lead(review)
                        stateText(review)
                        if !hidden {
                            Button {
                                editing = true
                            } label: {
                                Text.shell("Allocation targets")
                            }
                            .buttonStyle(.actionCapsule)
                            .accessibilityIdentifier("native.portfolio.targets")
                        }
                    }
                    Section {
                        ForEach(Array(lines.enumerated()), id: \.element.asset) { rank, line in
                            Button {
                                selection = selection == line.asset ? nil : line.asset
                            } label: {
                                row(line, rank: rank, estimated: review.isEstimated)
                            }
                            .buttonStyle(.plain).disabled(hidden)
                            .accessibilityAddTraits(selection == line.asset ? .isSelected : [])
                            .accessibilityIdentifier("native.portfolio.row.\(line.asset.rawValue.uuidString)")
                        }
                    }
                } else {
                    empty
                }
            }
            .navigationTitle(Text.shell("Portfolio review")).toolbarTitleDisplayMode(.inline)
            .accessibilityIdentifier("native.portfolio")
            .onChange(of: lines, initial: true) { if !editing { show(lines) } }
            .onChange(of: editing) { if !editing { show(lines) } }
            .sheet(isPresented: $editing) {
                if let review, let query {
                    NativePortfolioTargetsForm(lines: review.lines, locale: locale, query: query)
                }
            }
            .sheet(isPresented: $adding) {
                if let read = ledger.financialRead, let cutoff = ledger.financialDay(referenceDate) {
                    NativeInvestmentForm(
                        input: .init(
                            spaceID: read.basis.spaceID, cutoff: cutoff, currency: currency?.value?.reportingCurrency,
                            unitName: Localizer(locale: locale)("units")),
                        locale: locale)
                }
            }
        }

        private func lead(_ review: NativePortfolioReview) -> some View {
            VStack(alignment: .leading, spacing: 20) {
                VStack(alignment: .leading, spacing: 4) {
                    Text.shell("Portfolio value").font(Font.allo(.subheadline)).foregroundStyle(Lumen.secondaryInk)
                    LumenMoneyText(
                        money: review.total, currency: query?.reportingCurrency, size: .hero,
                        estimated: review.isEstimated)
                }
                .accessibilityElement(children: .combine).accessibilityIdentifier("native.portfolio.total")
                if !hidden, shares.contains(where: { $0.current != nil || $0.target != nil }) {
                    NativeAllocationBands(shares: shares, selection: $selection)
                }
            }
            .padding(.vertical, 4)
        }

        private var empty: some View {
            ContentUnavailableView {
                Text.shell("Add a holding to compare it with a target.").font(Font.allo(.body))
            } actions: {
                Button {
                    adding = true
                } label: {
                    Text.shell("New investment holding")
                }
                .buttonStyle(.actionCapsule).disabled(ledger.financialRead == nil).nativeWriteControl()
            }
            .lumenOpenRows()
            .accessibilityElement(children: .contain).accessibilityIdentifier("native.portfolio.empty")
        }

        private func show(_ lines: [NativePortfolioReview.Line]) {
            let next = lines.map(NativeAllocationShare.init)
            withAnimation(reduceMotion || shares.isEmpty ? nil : Motion.lumen) { shares = next }
            if !next.contains(where: { $0.id == selection }) { selection = nil }
        }

        @ViewBuilder private func stateText(_ review: NativePortfolioReview) -> some View {
            switch review.state {
            case .ready: EmptyView()
            case .missingPrices:
                Text.shell("Add the missing prices.")
                    .accessibilityIdentifier("native.portfolio.state.prices")
            case .zeroTotal: Text.shell("The portfolio value is zero, so it has no weights.")
            case .incompleteTargets where hidden: EmptyView()
            case .incompleteTargets where review.targetTotal.isZero:
                Text.shell("No holding has a target share.")
                    .accessibilityIdentifier("native.portfolio.state.targets")
            case .incompleteTargets:
                let total = NativePortfolioText.percent(review.targetTotal, locale: locale)
                Text.shell("Targets total \(total). Estimates need the whole portfolio.")
                    .accessibilityIdentifier("native.portfolio.state.targets")
            }
        }

        private func row(_ line: NativePortfolioReview.Line, rank: Int, estimated: Bool) -> some View {
            let layout =
                textSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
                : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: 12))
            return HStack(alignment: .firstTextBaseline, spacing: 12) {
                if !hidden {
                    RoundedRectangle(cornerRadius: Lumen.barRadius, style: .continuous)
                        .fill(OverviewColors(palette: palette).ink.opacity(NativeAllocationShare.strength(rank)))
                        .frame(width: 12, height: 12).accessibilityHidden(true)
                }
                VStack(alignment: .leading, spacing: 4) {
                    layout {
                        Text(verbatim: NativeNameMask.name(line.name, hidden: hidden))
                            .fontWeight(selection == line.asset ? .medium : .regular)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        OverviewAmount(money: line.value, estimated: estimated)
                    }
                    if !hidden {
                        layout {
                            weights(line).frame(maxWidth: .infinity, alignment: .leading)
                            if let adjustment = line.adjustment, !adjustment.isZero {
                                HStack(alignment: .firstTextBaseline, spacing: 4) {
                                    Text.shell("Adjustment")
                                    OverviewAmount(money: adjustment, signed: true, estimated: true)
                                }
                            }
                        }
                        .font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
                    }
                }
            }
            .contentShape(.rect)
            .accessibilityElement(children: .combine)
        }

        private func weights(_ line: NativePortfolioReview.Line) -> some View {
            let text = Localizer(locale: locale)
            let current = line.currentWeight.map { NativePortfolioText.percent($0, locale: locale) }
            let target = line.target.map { NativePortfolioText.percent($0, locale: locale) }
            let hasTargets = shares.contains { $0.target != nil }
            return HStack(spacing: 4) {
                Text(verbatim: current ?? "—")
                if hasTargets {
                    Image(systemName: "arrow.forward").imageScale(.small)
                    Text(verbatim: target ?? "—")
                }
            }
            .monospacedDigit()
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(
                Text(
                    verbatim: ([text("Current"), current ?? text("Unavailable")]
                        + (hasTargets ? [text("Target"), target ?? text("Unavailable")] : []))
                        .joined(separator: " ")))
        }
    }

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
            LumenForm {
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
                                Text.shell("Optional").foregroundStyle(Lumen.secondaryInk)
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
            .lumenSheetTitle("Allocation targets")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button {
                        Task { await cancel() }
                    } label: {
                        Text.shell("Cancel")
                    }.disabled(busy || unknown)
                }
            }
            .safeAreaBar(edge: .bottom) {
                Button {
                    Task { await advance() }
                } label: {
                    Text.shell(pending != nil ? (unknown ? "Check save status" : "Save") : "Review")
                        .font(Font.allo(.body, weight: .medium)).foregroundStyle(ShellTint.ink(for: palette))
                        .frame(maxWidth: .infinity, minHeight: 44)
                }
                .lumenPrimaryAction()
                .disabled(busy || ledger.isSaving || ledger.isLoading || targets == nil)
                .accessibilityIdentifier(pending == nil ? "native.portfolio.review" : "native.portfolio.save")
                .padding()
            }

        }

        private var targets: [EntityID<Asset>: ExactDecimal?]? {
            var result: [EntityID<Asset>: ExactDecimal?] = [:]
            for line in lines {
                let text = texts[line.asset] ?? ""
                if text.isEmpty { result.updateValue(nil, forKey: line.asset); continue }
                guard
                    let percent = NativeLocalizedDecimalInput.value(
                        text, maximumFractionDigits: 4, localeIdentifier: locale.identifier),
                    let fraction = NativePercentFraction.value(percent: percent), fraction <= .one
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
                        deviceID: ledger.deviceID, at: ledger.now())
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
            if await ledger.commit(pending.command, expectedBasis: pending.expectedBasis, at: ledger.now()) {
                dismiss()
            } else {
                failed = true; unknown = ledger.failure == .unknownOutcome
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
