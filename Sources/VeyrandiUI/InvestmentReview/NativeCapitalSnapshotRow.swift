#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeTrashSnapshots: View {
        let values: [CapitalSnapshot]

        var body: some View {
            ForEach(values, id: \.id) { NativeCapitalSnapshotRow(snapshot: $0, stale: false) }
        }
    }

    struct NativeCapitalSnapshotRow: View {
        let snapshot: CapitalSnapshot
        let stale: Bool

        private var origin: Text {
            switch snapshot.origin {
            case .monthEnd: Text.shell("Month end")
            case .saved: Text.shell("Saved")
            case .imported: Text.shell("Imported")
            }
        }

        var body: some View {
            VStack(alignment: .leading, spacing: 2) {
                LabeledContent {
                    OverviewAmount(money: snapshot.netWorth, estimated: snapshot.estimates.netWorth)
                } label: {
                    if let date = NativeFinancialDay.display(snapshot.date) {
                        Text(date, format: .dateTime.day().month().year())
                    }
                }
                origin
                    .font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
                if stale {
                    Text.shell("Later records changed this figure.").font(Font.allo(.footnote))
                }
            }
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("native.capital.snapshot.\(snapshot.origin.rawValue)")
        }
    }
#endif
