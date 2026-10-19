#if os(iOS)
    import SwiftUI
    import VeyrandiCore

    /// The readout above a plot in the Health header idiom (DESIGN.md section 5): a small label, a large value,
    /// a dates line, and a line of parts. It is a SwiftUI view that reads the projection and the selection; it
    /// is the first thing VoiceOver reads for the chart, and it is not a chart annotation.
    struct NativeChartReadout<Parts: View>: View {
        let label: Text
        let money: Money?
        var estimated = false
        var signed = false
        let caption: String
        @ViewBuilder let parts: Parts

        var body: some View {
            VStack(alignment: .leading, spacing: 4) {
                label.font(.subheadline).foregroundStyle(OverviewColors.secondaryLabel)
                OverviewAmount(money: money, prominent: true, signed: signed, estimated: estimated)
                Text(verbatim: caption).font(.caption).foregroundStyle(OverviewColors.secondaryLabel)
                parts
            }
        }
    }

    extension NativeChartReadout where Parts == EmptyView {
        init(label: Text, money: Money?, estimated: Bool = false, signed: Bool = false, caption: String) {
            self.label = label
            self.money = money
            self.estimated = estimated
            self.signed = signed
            self.caption = caption
            self.parts = EmptyView()
        }
    }
#endif
