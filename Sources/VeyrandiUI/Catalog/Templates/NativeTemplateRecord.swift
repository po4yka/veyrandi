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

        init(_ value: EntryTemplate, in book: LedgerBook?, hidden: Bool) {
            func shown(_ name: String?) -> String? { name.map { NativeNameMask.name($0, hidden: hidden) } }
            let catalog = book?.catalog
            let filed = value.candidate.category.flatMap { reference in
                catalog?.categories.first { $0.id == reference.id }
            }
            let unit = value.candidate.accountUnit.flatMap { reference in
                book?.units.first { $0.id == reference.id }
            }
            identity = filed.map { .of($0) } ?? (value.candidate.purpose == .income ? .income : nil)
            category = shown(filed?.name)
            account = shown(unit.flatMap { unit in book?.accounts.first { $0.id == unit.account.id }?.name })
            payee = shown(
                value.details.associations.counterparty.flatMap { reference in
                    catalog?.counterparties.first { $0.id == reference.id }?.name
                })
            tags =
                catalog?.tags.filter { tag in value.details.associations.tags.contains { $0.id == tag.id } }
                .compactMap { shown($0.name) } ?? []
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
        @ScaledMetric(relativeTo: .body) private var titleWidth = 110

        var body: some View {
            let names = NativeTemplateNames(value, in: ledger.book, hidden: hidden)
            HStack(alignment: textSize.isAccessibilitySize ? .top : .center, spacing: 12) {
                NativeTemplateMark(identity: names.identity, form: form, fill: fill)
                VStack(alignment: .leading, spacing: 8) {
                    if textSize.isAccessibilitySize {
                        stacked
                    } else {
                        ViewThatFits(in: .horizontal) {
                            HStack(alignment: .firstTextBaseline, spacing: 8) {
                                title.frame(
                                    minWidth: titleWidth, idealWidth: titleWidth, maxWidth: .infinity,
                                    alignment: .leading)
                                amount.fixedSize(horizontal: true, vertical: true)
                            }
                            stacked
                        }
                    }
                    if form == .row { detail(names) }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .accessibilityElement(children: .combine)
        }

        private var stacked: some View {
            VStack(alignment: .leading, spacing: 4) {
                title
                amount.fittedFigure()
            }
        }

        private var title: some View {
            Text(verbatim: NativeNameMask.name(value.name, hidden: hidden)).nativeTemplateInk(fill, order: 1)
        }

        @ViewBuilder private func detail(_ names: NativeTemplateNames) -> some View {
            let parts = [names.payee, names.category, names.account].compactMap { $0 }
            Group {
                if parts.isEmpty {
                    Text.shell(value.candidate.purpose == .income ? "Income" : "Expense")
                } else {
                    Text(verbatim: parts.joined(separator: " · "))
                }
            }
            .font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
            .nativeTemplateInk(fill, order: 3)
        }

        private var figure: Font? {
            form == .lead ? Lumen.figureFont(22, weight: .semibold, relativeTo: .title2) : nil
        }

        @ViewBuilder private var amount: some View {
            if let money = value.candidate.amount {
                let income = value.candidate.purpose == .income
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
                    NativeTemplateRule().frame(width: 40)
                }
                .foregroundStyle(Lumen.secondaryInk)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text.shell("Amount"))
                .accessibilityValue(Text.shell("Not set"))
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
            let names = NativeTemplateNames(value, in: ledger.book, hidden: hidden)
            NativeTemplateRow(value: value, form: .lead, fill: fill)
            if !value.metadata.state.isActive { Text.shell("Archived").foregroundStyle(Lumen.secondaryInk) }
            field("Record type", Text.shell(income ? "Income" : "Expense"), order: 3)
            if value.candidate.accountUnit == nil {
                field("Account", Text.shell("Choose when used"), order: 4, open: true)
            } else {
                field("Account", names.account.map { Text(verbatim: $0) } ?? Text.shell("Unavailable"), order: 4)
            }
            if value.candidate.category == nil {
                field("Category", Text.shell("No category"), order: 5, open: true)
            } else {
                field("Category", names.category.map { Text(verbatim: $0) } ?? Text.shell("Unavailable"), order: 5)
            }
            field("Date", Text.shell("Today"), order: 6)
            if value.details.associations.counterparty != nil {
                field(
                    income ? "Payer" : "Payee", names.payee.map { Text(verbatim: $0) } ?? Text.shell("Unavailable"),
                    order: 7)
            }
            if !names.tags.isEmpty {
                field(
                    "Tags", Text(verbatim: names.tags.formatted(.list(type: .and).locale(locale))), order: 8)
            }
            if value.details.excludedFromReports {
                field("Reports", Text.shell("Excluded from reports"), order: 8)
            }
            if let note = value.details.note, !hidden { field("Note", Text(verbatim: note), order: 8) }
        }

        private var income: Bool { value.candidate.purpose == .income }

        private func field(_ title: LocalizedStringKey, _ text: Text, order: Int, open: Bool = false) -> some View {
            LabeledContent {
                text.foregroundStyle(open ? Lumen.secondaryInk : Color.primary)
                    .multilineTextAlignment(.trailing)
                    .nativeTemplateInk(fill, order: order, open: open)
            } label: {
                Text.shell(title)
            }
            .accessibilityElement(children: .combine)
        }
    }
#endif
