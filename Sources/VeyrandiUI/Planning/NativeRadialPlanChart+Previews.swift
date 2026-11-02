#if os(iOS) && DEBUG
    import SwiftUI
    import VeyrandiCore

    /// Synthetic spokes for previews only. By month: October EUR 36.89 and every other month EUR 12.98. By
    /// subscription: Domain renewal EUR 286.92, Music streaming EUR 119.88, Cloud storage EUR 35.88 (12-month
    /// totals). Flat: every month EUR 36.89. Many: 24 services whose 12-month totals run from EUR 3.99 to EUR 26.99
    /// in steps of 1.00, a crowded plot. The plotted values are the same numbers as `Double`, for geometry only;
    /// every label is a literal text.
    private enum RadialPlanPreview {
        static let months = ["Oct", "Nov", "Dec", "Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep"]
        static let russianMonths = ["окт", "ноя", "дек", "янв", "фев", "мар", "апр", "май", "июн", "июл", "авг", "сен"]

        static func byMonth(russian: Bool = false, flat: Bool = false) -> [NativeRadialPlanItem] {
            (russian ? russianMonths : months).enumerated().map { index, name in
                let large = flat || index == 0
                let amount = large ? "36.89" : "12.98"
                return .init(
                    id: "month-\(index)", value: large ? 36.89 : 12.98, mark: .month(name), name: name,
                    accessibilityLabel: "\(name), planned EUR \(amount)", spoken: "EUR \(amount)")
            }
        }

        static let many: [NativeRadialPlanItem] = (0..<24).map { index in
            let name = "Service \(index + 1)"
            let amount = "\(3 + index).99"
            return .init(
                id: "service-\(index)", value: Double(3 + index) + 0.99, mark: .initial("S"), name: name,
                accessibilityLabel: "\(name), planned EUR \(amount) in 12 months", spoken: "EUR \(amount)")
        }

        static let bySubscription: [NativeRadialPlanItem] = [
            .init(
                id: "domain", value: 286.92, mark: .initial("D"), name: "Domain renewal",
                accessibilityLabel: "Domain renewal, planned EUR 286.92 in 12 months", spoken: "EUR 286.92"),
            .init(
                id: "music", value: 119.88, mark: .initial("M"), name: "Music streaming",
                accessibilityLabel: "Music streaming, planned EUR 119.88 in 12 months", spoken: "EUR 119.88"),
            .init(
                id: "cloud", value: 35.88, mark: .initial("C"), name: "Cloud storage",
                accessibilityLabel: "Cloud storage, planned EUR 35.88 in 12 months", spoken: "EUR 35.88"),
        ]
    }

    private struct RadialPlanPreviewHost: View {
        let items: [NativeRadialPlanItem]
        var smooth = true
        @State var selection: String?

        var body: some View {
            NativeRadialPlanChart(
                items: items, selection: $selection, smooth: smooth, currency: .eur,
                title: "Planned cost", summary: "Planned charges of the next 12 months"
            )
            .padding(16)
        }
    }

    #Preview("By month") {
        RadialPlanPreviewHost(items: RadialPlanPreview.byMonth())
    }

    #Preview("October selected") {
        RadialPlanPreviewHost(items: RadialPlanPreview.byMonth(), selection: "month-0")
    }

    #Preview("Same each month") {
        RadialPlanPreviewHost(items: RadialPlanPreview.byMonth(flat: true))
    }

    #Preview("By subscription") {
        RadialPlanPreviewHost(items: RadialPlanPreview.bySubscription, smooth: false, selection: "music")
    }

    #Preview("Russian") {
        RadialPlanPreviewHost(items: RadialPlanPreview.byMonth(russian: true))
            .environment(\.locale, Locale(identifier: "ru_RU"))
    }

    #Preview("Accessibility size") {
        RadialPlanPreviewHost(items: RadialPlanPreview.byMonth(), selection: "month-0")
            .environment(\.dynamicTypeSize, .accessibility3)
    }

    #Preview("24 subscriptions") {
        RadialPlanPreviewHost(items: RadialPlanPreview.many, smooth: false)
    }

    #Preview("Empty plot") {
        RadialPlanPreviewHost(items: [])
    }

    #Preview("iPad width", traits: .fixedLayout(width: 834, height: 600)) {
        RadialPlanPreviewHost(items: RadialPlanPreview.byMonth(), selection: "month-0")
    }
#endif
