import SwiftUI
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPresentation

struct MacRecordScope: Equatable {
    var name: Text?
    var period: FinancialDateRange?
}

struct MacShowRecords {
    let open: ([EntityID<LedgerEvent>], MacRecordScope) -> Void

    func callAsFunction(_ ids: [EntityID<LedgerEvent>], name: Text? = nil, period: FinancialDateRange? = nil) {
        open(ids, .init(name: name, period: period))
    }

    func callAsFunction(_ ids: [EntityID<LedgerEvent>], name: Text? = nil, day: FinancialDate) {
        open(ids, .init(name: name, period: .init(checkedStart: day, end: day)))
    }
}

extension NativeOverviewCategory {
    var macName: Text {
        if let name { return Text(verbatim: name) }
        return isOther ? Text("Other") : Text("Uncategorized")
    }
}

struct MacRecordScopeLabel: View {
    let scope: MacRecordScope
    let clearable: Bool
    let clear: () -> Void
    @Environment(\.amountsHidden) private var hidden

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack {
                label; button
            }
            VStack(alignment: .leading) {
                label; button
            }
        }
    }

    private var label: some View {
        Label {
            HStack(spacing: 4) {
                (hidden ? nil : scope.name) ?? Text("Selected records")
                if let period = scope.period {
                    Text(verbatim: "·")
                    MacPeriodText(period: period).fixedSize()
                }
            }
        } icon: {
            Image(systemName: "line.3.horizontal.decrease")
        }
        .lineLimit(1)
        .accessibilityElement(children: .combine).accessibilityIdentifier("recordScope")
    }

    @ViewBuilder private var button: some View {
        if clearable { Button("Show all records", action: clear).fixedSize() }
    }
}
