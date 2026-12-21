#if os(iOS)
    import SwiftUI
    import VeyrandiCore

    struct NativeChartReadout<Parts: View>: View {
        let label: Text
        let money: Money?
        var estimated = false
        var signed = false
        var time: (shown: String, spoken: String)?
        let caption: String
        @ViewBuilder let parts: Parts

        var body: some View {
            VStack(alignment: .leading, spacing: 4) {
                label.font(Font.allo(.subheadline)).foregroundStyle(OverviewColors.secondaryLabel)
                OverviewAmount(money: money, prominent: true, signed: signed, estimated: estimated, time: time)
                Text(verbatim: caption).font(Font.allo(.caption)).foregroundStyle(OverviewColors.secondaryLabel)
                parts
            }
        }
    }

    extension NativeChartReadout where Parts == EmptyView {
        init(
            label: Text, money: Money?, estimated: Bool = false, signed: Bool = false,
            time: (shown: String, spoken: String)? = nil, caption: String
        ) {
            self.label = label
            self.money = money
            self.estimated = estimated
            self.signed = signed
            self.time = time
            self.caption = caption
            self.parts = EmptyView()
        }
    }
#endif
