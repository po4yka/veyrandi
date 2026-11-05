import SwiftUI
import VeyrandiApplication
import VeyrandiCore
import WidgetKit

/// The total of the active accounts in the reporting currency, with the largest accounts.
struct AccountsWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(
            kind: "dev.po4yka.veyrandi.accounts", intent: AccountsWidgetIntent.self, provider: SurfaceProvider()
        ) { entry in
            SurfaceWidgetView(block: .accounts, entry: entry) { AccountsView(page: $0) }
        }
        .configurationDisplayName(Text(verbatim: SystemSurfaceText.current("Accounts")))
        .description(Text(verbatim: SystemSurfaceText.current("The total of your accounts.")))
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
    }
}

struct AccountsView: View {
    let page: SurfacePage

    var body: some View {
        Group {
            if let accounts = page.content.accounts, !accounts.rows.isEmpty {
                let lines = AccountsLines(page: page, accounts: accounts)
                if page.isGeneric {
                    SurfaceGenericSmall(
                        page: page, block: .accounts, title: lines.countPhrase, period: page.text("Today"),
                        label: page.text("\(SurfaceBlock.accounts.name(page.text)), \(lines.countPhrase), open to view")
                    )
                } else {
                    lines.layout
                }
            } else {
                SurfaceEmpty(page: page, block: .accounts, title: page.text("No accounts"))
            }
        }
        .widgetURL(SurfaceBlock.accounts.link(page.content).url)
    }
}

@MainActor
struct AccountsLines {
    let page: SurfacePage
    let accounts: SystemSurfaceAccounts

    private var text: SystemSurfaceText { page.text }
    private var name: String { SurfaceBlock.accounts.name(text) }
    private var limit: Int { page.family == .systemLarge ? 6 : page.family == .systemMedium ? 3 : 2 }
    private var rows: [SystemSurfaceAccounts.Row] { Array(accounts.rows.prefix(limit)) }
    var countPhrase: String { text("\(accounts.rows.count) accounts") }

    private var facts: [String] {
        var facts: [String] = []
        if page.family == .systemSmall {
            facts = [text("Today"), countPhrase]
        } else if let date = accounts.ratesDate {
            facts = [text("Rates of \(text.dayMonth(date))")]
        } else {
            facts = [text("Today")]
        }
        if page.family == .systemMedium { facts.append(page.space) }
        if accounts.missingRates > 0 { facts.append(text("Incomplete")) }
        if page.family != .systemSmall, rows.count < accounts.rows.count {
            facts.append(text("\(rows.count) of \(accounts.rows.count) accounts"))
        }
        return facts
    }

    var layout: some View {
        VStack(alignment: .leading, spacing: 4) {
            header
            if page.family != .systemMedium {
                Spacer(minLength: 0)
                SurfaceHero(page: page, amount: accounts.total)
            }
            SurfaceCaption(text: text, facts: facts, updated: page.updated, isCompact: page.family == .systemSmall)
            if accounts.missingRates > 0, !page.isHidden, !page.dropsDetail {
                SurfaceStatus(
                    symbol: "exclamationmark.circle", text: text("\(accounts.missingRates) rates missing"),
                    color: .secondary)
            }
            if page.family != .systemSmall {
                list
            } else if !page.dropsDetail {
                pairs
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: page.spoken(label)))
    }

    private var header: some View {
        let total = page.family == .systemMedium ? page.amount(accounts.total) : nil
        return SurfaceHeader(
            block: .accounts, text: text,
            trailing: total ?? (page.family == .systemSmall ? page.spaceInitial : page.space),
            trailingIsFigure: total != nil, isSensitive: page.isSensitive)
    }

    private var pairs: some View {
        HStack(spacing: 12) {
            ForEach(rows, id: \.unitID) { row in
                SurfaceFigurePair(label: row.name, value: page.amount(row.converted), isSensitive: page.isSensitive)
            }
        }
    }

    private var list: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(rows, id: \.unitID) { row in
                Link(destination: SystemSurfaceLink.account(spaceID: page.content.spaceID, unitID: row.unitID).url) {
                    SurfaceRow(
                        symbol: "building.columns", name: row.name, detail: detail(row),
                        amount: page.amount(row.converted) ?? text("No rate"), isSensitive: page.isSensitive)
                }
            }
        }
    }

    /// The currency code, or the original balance of an account in another currency.
    private func detail(_ row: SystemSurfaceAccounts.Row) -> String {
        guard row.currency != page.currency else { return row.currency }
        if page.isHidden { return text.mask(currencyCode: row.currency) }
        return row.original.map { text.money($0, precision: .exact) } ?? row.currency
    }

    private var label: String {
        if page.isHidden { return page.hiddenLabel(.accounts, period: text("today")) }
        let total = accounts.total.map { text.spoken($0) } ?? text("incomplete total")
        let inAccounts = text("in \(accounts.rows.count) accounts")
        var label = text("\(name), \(page.space): \(total) \(inAccounts) as of today")
        if page.family != .systemSmall, let date = accounts.ratesDate {
            label = text("\(name), \(page.space): \(total) \(inAccounts) at the rates of \(text.spokenDay(date))")
        }
        var clauses = [label]
        if accounts.missingRates > 0 { clauses.append(text("\(accounts.missingRates) rates missing")) }
        if page.family != .systemSmall {
            let said = rows.map { row in
                text("\(row.name) \(row.converted.map { text.spoken($0) } ?? text("no rate"))")
            }
            clauses.append(said.formatted(.list(type: .and).locale(text.locale)))
            if rows.count < accounts.rows.count { clauses.append(text("\(rows.count) shown")) }
        }
        return text.clauses(clauses)
    }
}
