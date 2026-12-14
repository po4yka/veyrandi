#if os(iOS) && DEBUG
    import SwiftUI
    import VeyrandiPresentation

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
