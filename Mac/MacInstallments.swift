import Foundation
import SwiftUI
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPresentation

struct MacInstallments {
    var enabled = false
    var count = 3
    var first = Date()
    var fees = ""
    var interest = ""
    var interval = NativePartsInterval.month

    func terms(currency: Currency, locale: Locale) -> NativePayInParts? {
        guard enabled, let day = MacFinancialDateText.localDay(first),
            let fee = LocalizedMoneyInput.money(fees, currency: currency, locale: locale),
            let cost = LocalizedMoneyInput.money(interest, currency: currency, locale: locale)
        else { return nil }
        return NativePayInParts.ifValid(count: count, firstPayment: day, fees: fee, interest: cost, every: interval)
    }
}

struct MacInstallmentFields: View {
    @Environment(\.locale) private var locale
    @Binding var draft: MacInstallments

    var body: some View {
        Toggle("Pay in parts", isOn: $draft.enabled)
            .toggleStyle(.checkbox).macSolidTint().accessibilityIdentifier("partsEnabled")
        if draft.enabled {
            Stepper(value: $draft.count, in: 2...120) {
                LabeledContent("Payments", value: draft.count.formatted(.number.locale(locale)))
            }
            DatePicker("First payment", selection: $draft.first, displayedComponents: .date)
            Picker("Repeat", selection: $draft.interval) {
                Text("Weekly").tag(NativePartsInterval.week)
                Text("Monthly").tag(NativePartsInterval.month)
            }
            TextField("Total fees", text: $draft.fees).accessibilityIdentifier("purchaseFees")
            TextField("Total interest", text: $draft.interest).accessibilityIdentifier("purchaseInterest")
            Text("Enter zero if there are no fees or interest.").font(Font.allo(.footnote)).foregroundStyle(.secondary)
        }
    }
}

struct MacInstallmentResult: View {
    let check: NativePurchaseCheck

    var body: some View {
        if let parts = check.parts {
            Section("Payment schedule") {
                if case .value(let value) = parts {
                    LabeledContent("Total to pay") { MacMoneyText(money: value.totalPaid) }
                        .accessibilityIdentifier("purchaseTotalPaid")
                    LabeledContent("Extra cost") { MacMoneyText(money: value.extraCost) }
                    ForEach(value.payments.indices, id: \.self) { index in
                        let item = value.payments[index]
                        DisclosureGroup {
                            LabeledContent("Principal") { MacMoneyText(money: item.principal) }
                            LabeledContent("Fees") { MacMoneyText(money: item.fee) }
                            LabeledContent("Interest") { MacMoneyText(money: item.interest) }
                        } label: {
                            HStack {
                                MacFinancialDateText(day: item.day)
                                Spacer()
                                MacMoneyText(money: item.total)
                            }
                        }
                    }
                } else {
                    Text("Check the price, number of payments, fees and interest.")
                }
            }
        }
        if case .value(let value) = check.independence {
            Section("Financial independence") {
                LabeledContent("Cost") { MacMoneyText(money: value.cost) }
                LabeledContent("Years without the purchase") {
                    Text(value.delay.without.years, format: .number.precision(.fractionLength(0...2)))
                }
                LabeledContent("Years with the purchase") {
                    Text(value.delay.with.years, format: .number.precision(.fractionLength(0...2)))
                }
            }
        } else if case .unavailable(.independence) = check.independence {
            Text("The target is out of reach with these assumptions.")
        }
    }
}
