#if os(iOS) && DEBUG
    import SwiftUI

    /// Synthetic hours bars. The paid hours of the pay period are 160. A purchase of EUR 1,200.00 against a net
    /// pay of EUR 3,000.00 is 0.4 of the pay, so the hours are 64 and the fill covers 40 percent. A purchase
    /// above the pay clamps to the full track. Missing pay or exchange rates, and hidden amounts, draw the empty
    /// track and no labels.
    private enum HoursBarPreviewFixture {
        static let paidHours = "160"
        static let fraction = 0.4
    }

    private struct HoursBarPreviewHost: View {
        let fraction: Double?

        var body: some View {
            List {
                Section {
                    NativeOverviewHoursBar(fraction: fraction, paidHours: HoursBarPreviewFixture.paidHours)
                }
            }
        }
    }

    #Preview("Forty percent") {
        HoursBarPreviewHost(fraction: HoursBarPreviewFixture.fraction)
    }

    #Preview("Full track") {
        HoursBarPreviewHost(fraction: 1)
    }

    #Preview("Zero hours") {
        HoursBarPreviewHost(fraction: 0)
    }

    #Preview("Net pay missing") {
        HoursBarPreviewHost(fraction: nil)
    }

    #Preview("Amounts hidden") {
        HoursBarPreviewHost(fraction: nil).environment(\.amountsHidden, true)
    }

    #Preview("Russian") {
        HoursBarPreviewHost(fraction: HoursBarPreviewFixture.fraction)
            .environment(\.locale, Locale(identifier: "ru_RU"))
    }

    #Preview("Accessibility size") {
        HoursBarPreviewHost(fraction: HoursBarPreviewFixture.fraction)
            .environment(\.dynamicTypeSize, .accessibility3)
    }

    #Preview("iPad width", traits: .fixedLayout(width: 834, height: 220)) {
        HoursBarPreviewHost(fraction: HoursBarPreviewFixture.fraction)
    }
#endif
