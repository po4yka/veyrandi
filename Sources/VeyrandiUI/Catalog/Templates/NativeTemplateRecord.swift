#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    private struct NativeTemplateNames {
        let identity: NativeEntityIdentity?
        let category: String?
        let account: String?
        let payee: String?
        let tags: [String]

        init(_ value: EntryTemplate, in book: LedgerBook?, hidden: Bool, locale: Locale) {
            let missing = Localizer(locale: locale)("Unavailable")
            func shown(_ name: String?) -> String { name.map { NativeNameMask.name($0, hidden: hidden) } ?? missing }
            let catalog = book?.catalog
            let filed = value.candidate.category.flatMap { reference in
                catalog?.categories.first { $0.id == reference.id }
            }
            let unfiled: NativeEntityIdentity? = value.candidate.purpose == .income && !hidden ? .income : nil
            identity = filed.map { .of($0) } ?? (value.candidate.category == nil ? unfiled : .uncategorized)
            category = value.candidate.category.map { _ in shown(filed?.name) }
            account = value.candidate.accountUnit.map { reference in
                let unit = book?.units.first { $0.id == reference.id }
                return shown(book?.accounts.first { $0.id == unit?.account.id }?.name)
            }
            payee = value.details.associations.counterparty.map { reference in
                shown(catalog?.counterparties.first { $0.id == reference.id }?.name)
            }
            let references = value.details.associations.tags
            let known = catalog?.tags.filter { tag in references.contains { $0.id == tag.id } } ?? []
            tags = known.map { shown($0.name) } + (known.count < references.count ? [missing] : [])
        }
    }

    struct NativeTemplateRow: View {
        let value: EntryTemplate
        var form = NativeEntityMark.Form.row
        var fill = 1.0
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale
        @Environment(\.dynamicTypeSize) private var textSize

        var body: some View {
            let names = NativeTemplateNames(value, in: ledger.book, hidden: hidden, locale: locale)
            HStack(alignment: textSize.isAccessibilitySize ? .top : .center, spacing: 12) {
                NativeTemplateMark(identity: names.identity, form: form, fill: fill)
                VStack(alignment: .leading, spacing: 8) {
                    LabeledContent {
                        amount
                    } label: {
                        Text(verbatim: NativeNameMask.name(value.name, hidden: hidden))
                            .nativeTemplateInk(fill, order: 1)
                    }
                    .labeledContentStyle(NativeTransactionLabeledContentStyle())
                    if form == .row { detail(names) }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .accessibilityElement(children: .combine)
        }

        private var income: Bool { value.candidate.purpose == .income }

        private func detail(_ names: NativeTemplateNames) -> some View {
            var parts = [names.payee, names.category, names.account].compactMap { $0 }
            if parts.isEmpty || (value.candidate.amount == nil && !hidden) {
                parts.insert(Localizer(locale: locale)(hidden ? "Record" : income ? "Income" : "Expense"), at: 0)
            }
            let layout =
                textSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: 12))
                : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: 4))
            return layout {
                Text(verbatim: parts.joined(separator: " · ")).nativeTemplateInk(fill, order: 3)
                if names.account == nil {
                    NativeTemplateRule(width: 44)
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel(Text.shell("Account"))
                        .accessibilityValue(Text.shell("Choose when used"))
                }
            }
            .font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
        }

        private var figure: Font? {
            form == .lead ? Lumen.figureFont(22, weight: .semibold, relativeTo: .title2) : nil
        }

        @ViewBuilder private var amount: some View {
            if let money = value.candidate.amount {
                Group {
                    if hidden {
                        Text(HeroFigure.parts(for: .hidden(money.currency), locale: locale))
                            .accessibilityLabel(Text.shell("Amounts are hidden"))
                    } else {
                        Text(verbatim: Localizer(locale: locale).money(income ? money : money.negated(), signed: true))
                            .monospacedDigit()
                            .foregroundStyle(income ? Color("OverviewPositive", bundle: .presentation) : Color.primary)
                    }
                }
                .font(figure).nativeTemplateInk(fill, order: 2)
            } else {
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Text(verbatim: value.currency.code)
                    NativeTemplateRule(width: 44)
                }
                .foregroundStyle(Lumen.secondaryInk)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text.shell("Amount"))
                .accessibilityValue(
                    Text(verbatim: "\(value.currency.code), \(Localizer(locale: locale)("Not set"))"))
            }
        }
    }

    struct NativeTemplateRecord: View {
        let value: EntryTemplate
        let fill: Double
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale

        var body: some View {
            let names = NativeTemplateNames(value, in: ledger.book, hidden: hidden, locale: locale)
            let income = value.candidate.purpose == .income
            let localized = Localizer(locale: locale)
            NativeTemplateRow(value: value, form: .lead, fill: fill)
                .alignmentGuide(.listRowSeparatorLeading) { $0[.leading] }
            if !hidden { field("Record type", localized(income ? "Income" : "Expense"), order: 3) }
            field("Account", names.account, open: "Choose when used", order: 4)
            field("Category", names.category, open: "No category", order: 5)
            if let payee = names.payee { field(income && !hidden ? "Payer" : "Payee", payee, order: 6) }
            if !names.tags.isEmpty {
                field("Tags", names.tags.formatted(.list(type: .and).locale(locale)), order: 7)
            }
            if value.details.excludedFromReports { field("Reports", localized("Excluded from reports"), order: 8) }
            if let note = value.details.note, !hidden { field("Note", note, order: 8) }
        }

        private func field(
            _ title: LocalizedStringKey, _ value: String?, open: LocalizedStringKey = "Not set", order: Int
        ) -> some View {
            LabeledContent {
                (value.map { Text(verbatim: $0) } ?? Text.shell(open))
                    .foregroundStyle(value == nil ? Lumen.secondaryInk : Color.primary)
                    .multilineTextAlignment(.trailing)
                    .nativeTemplateInk(fill, order: order, open: value == nil)
            } label: {
                Text.shell(title)
            }
            .accessibilityElement(children: .combine)
        }
    }
#endif
