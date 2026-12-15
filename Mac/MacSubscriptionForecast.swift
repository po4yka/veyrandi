import Foundation
import SwiftUI
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPresentation

struct MacSubscriptionForecast: View {
    let plan: NativeSubscriptionPlan
    let open: (NativePlannedItem.Source) -> Void
    @State private var selected: String?
    @State private var hover: String?

    private var focus: NativeSubscriptionPlanMonth? {
        plan.months.first { $0.id == (hover ?? selected) }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HStack {
                    MacPeriodText(period: plan.window).fontWeight(.medium)
                    Spacer()
                    if !plan.isComplete { Text("Incomplete total") }
                    LumenMoneyText(money: plan.total, currency: plan.currency)
                }
                if !plan.gaps.isEmpty {
                    ForEach(plan.gaps.indices, id: \.self) { index in
                        let gap = plan.gaps[index]
                        HStack {
                            Text(verbatim: gap.name)
                            MacFinancialDateText(day: gap.date)
                            Text("Price unavailable")
                        }
                    }
                }
                if plan.hasPlottedCharges {
                    HStack(alignment: .top, spacing: 24) {
                        months
                        Divider()
                        charges.frame(minWidth: 280)
                    }
                } else if plan.otherCurrency.isEmpty && plan.gaps.isEmpty {
                    ContentUnavailableView("No planned payments", systemImage: "calendar")
                }
                if !plan.otherCurrency.isEmpty {
                    Divider()
                    Text("Other currencies").fontWeight(.medium)
                    ForEach(plan.otherCurrency) { row in
                        charge(row.name, amount: row.total, id: row.subscriptionID)
                    }
                }
            }.padding()
        }.onChange(of: plan) {
            selected = nil
            hover = nil
        }
    }

    private var months: some View {
        let peak = plan.months.map { $0.total.amount.doubleApproximation }.max() ?? 0
        return VStack(alignment: .leading, spacing: 12) {
            ForEach(plan.months) { month in
                Button {
                    selected = selected == month.id ? nil : month.id
                } label: {
                    HStack {
                        MacFinancialDateText(day: month.start).frame(minWidth: 105, alignment: .leading)
                        GeometryReader { proxy in
                            let ratio = peak > 0 ? month.total.amount.doubleApproximation / peak : 0
                            Capsule().fill(Lumen.income).frame(width: proxy.size.width * max(0, min(1, ratio)))
                                .opacity(month.id == focus?.id ? 1 : 0.64)
                        }.frame(height: 12).accessibilityHidden(true)
                        if month.hasGap {
                            Text("Incomplete total")
                        } else {
                            MacMoneyText(money: month.total)
                        }
                    }.contentShape(.rect)
                }
                .buttonStyle(.plain)
                .onHover { inside in hover = inside ? month.id : nil }
                .accessibilityAddTraits(selected == month.id ? .isSelected : [])
            }
        }
    }

    @ViewBuilder private var charges: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let focus {
                MacFinancialDateText(day: focus.start).fontWeight(.medium)
                if focus.charges.isEmpty { Text("No planned payments") }
                ForEach(focus.charges) { item in
                    MacFinancialDateText(day: item.date).foregroundStyle(.secondary)
                    charge(item.name, amount: item.amount, id: item.subscriptionID)
                }
            } else {
                Text("Subscriptions").fontWeight(.medium)
                ForEach(plan.rows) { row in
                    charge(row.name, amount: row.hasGap ? nil : row.total, id: row.subscriptionID)
                }
            }
        }
    }

    private func charge(_ name: String, amount: Money?, id: EntityID<Subscription>) -> some View {
        Button {
            open(.subscription(id))
        } label: {
            HStack {
                Text(verbatim: name)
                Spacer()
                LumenMoneyText(money: amount, size: .row)
            }.contentShape(.rect)
        }.buttonStyle(.plain)
    }
}
