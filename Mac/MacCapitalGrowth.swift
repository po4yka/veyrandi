import SwiftUI
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPresentation

struct MacCapitalGrowth: View {
    let read: FinancialEngineRead
    let request: MacReport.Request
    let initial: Money?
    @Environment(\.dismiss) private var dismiss
    @Environment(\.locale) private var locale
    @State private var start = ""
    @State private var contribution = ""
    @State private var withdraws = false
    @State private var rate = ""
    @State private var inflation = ""
    @State private var fees = ""
    @State private var tax = ""
    @State private var years = 10
    @State private var loaded = false
    @State private var completed: NativeCapitalGrowthInput?
    @State private var result: NativeCapitalGrowthResult?
    @State private var selection: FinancialDate?

    private var input: NativeCapitalGrowthInput? {
        let currency = request.currency
        guard let initial = decimal(start, digits: currency.minorUnits),
            let flow = decimal(contribution, digits: currency.minorUnits),
            let rate = decimal(rate), let inflation = decimal(inflation), let fee = decimal(fees),
            let tax = decimal(tax)
        else { return nil }
        var value = NativeCapitalGrowthInput(start: Money(initial, currency: currency))
        value.monthlyContribution = Money(flow, currency: currency)
        value.withdraws = withdraws
        value.annualReturnPercent = rate
        value.annualInflationPercent = inflation
        value.annualFeePercent = fee
        value.taxPercent = tax
        value.years = years
        return value
    }

    private func decimal(_ text: String, digits: Int = 4) -> ExactDecimal? {
        if text.trimmingCharacters(in: .whitespaces).isEmpty { return .zero }
        return NativeLocalizedDecimalInput.value(
            text, maximumFractionDigits: digits, localeIdentifier: locale.identifier)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Growth scenario").fontWeight(.medium)
                Spacer()
                Button("Done") { dismiss() }.keyboardShortcut(.cancelAction)
            }
            HSplitView {
                assumptions.frame(minWidth: 340)
                Group {
                    if let input, completed != input {
                        ProgressView()
                    } else if input != nil, let result {
                        projection(result)
                    } else {
                        ContentUnavailableView("Check the assumptions", systemImage: "exclamationmark.triangle")
                    }
                }.frame(minWidth: 380, maxWidth: .infinity, maxHeight: .infinity)
            }
            Text("An estimate from these assumptions. Records stay unchanged.").foregroundStyle(.secondary)
        }
        .padding().frame(minWidth: 780, idealWidth: 990, minHeight: 440, idealHeight: 570)
        .onAppear {
            guard !loaded else { return }
            loaded = true
            if let initial, !initial.isNegative, initial.currency == request.currency {
                start = LocalizedMoneyInput.text(initial, locale: locale)
            }
        }
        .task(id: input) { await calculate() }
    }

    private var assumptions: some View {
        Form {
            LabeledContent("Currency", value: request.currency.code)
            TextField("Starting capital", text: $start).accessibilityIdentifier("growthStart")
            Picker("Monthly flow", selection: $withdraws) {
                Text("Set aside each month").tag(false)
                Text("Monthly withdrawal").tag(true)
            }
            TextField(
                withdraws ? LocalizedStringKey("Monthly withdrawal") : "Set aside each month", text: $contribution
            )
            .accessibilityIdentifier("growthContribution")
            TextField("Return per year, %", text: $rate)
            TextField("Inflation per year, %", text: $inflation)
            TextField("Fees per year, %", text: $fees)
            TextField("Tax on gains, %", text: $tax)
            Stepper(value: $years, in: NativeCapitalGrowthProjection.years) {
                LabeledContent("Years", value: years.formatted(.number.locale(locale)))
            }
        }.formStyle(.grouped)
    }

    private struct Point: Identifiable {
        let value: CapitalGrowthPoint
        var id: FinancialDate { value.date }
    }

    private func projection(_ value: NativeCapitalGrowthResult) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            if let depletion = value.depletion {
                LabeledContent("Capital runs out") { MacFinancialDateText(day: depletion.date) }
            }
            LabeledContent("Value") { figure(value.nominal).accessibilityIdentifier("growthValue") }
            LabeledContent("In today's money") { figure(value.real) }
            LabeledContent("Paid in") { figure(value.contributed) }
            LabeledContent("Fees") { figure(value.fees) }
            LabeledContent("Tax") { figure(value.tax) }
            Table(value.scenario.path.map(Point.init), selection: $selection) {
                TableColumn("Date") { row in MacFinancialDateText(day: row.value.date) }
                TableColumn("Value") { row in figure(row.value.nominal) }
                TableColumn("In today's money") { row in figure(row.value.real) }
            }
        }.padding(.leading)
    }

    private func figure(_ quantity: ExactQuantity) -> some View {
        LumenMoneyText(money: quantity.quantizedMoney?.money, currency: request.currency, size: .row, estimated: true)
    }

    private func calculate() async {
        selection = nil
        guard let input else { result = nil; completed = nil; return }
        let output = await Self.project(input, read: read, today: request.today)
        guard !Task.isCancelled else { return }
        result = output
        completed = input
    }

    @concurrent private static func project(
        _ input: NativeCapitalGrowthInput, read: FinancialEngineRead, today: FinancialDate
    ) async -> NativeCapitalGrowthResult? {
        NativeCapitalGrowthProjection.result(input, read: read, today: today)
    }
}
