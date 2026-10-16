#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// The same palette cover identifies a context on Overview and its native detail.
    struct NativeOverviewContextCover: View {
        let trip: NativeOverviewTrip
        @Environment(\.nativePalette) private var palette
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(\.dynamicTypeSize) private var dynamicTypeSize
        private var prefix: String { ShellTint.assetName(for: palette).replacingOccurrences(of: "Tint", with: "") }
        private var pale: Color { Color(prefix + "CoverPale", bundle: .module) }
        private var daysUntilStart: Int? {
            guard let today = NativeFinancialDay.from(referenceDate ?? Date()), today < trip.definition.dates.start
            else { return nil }
            return today.days(to: trip.definition.dates.start)
        }

        var body: some View {
            VStack(alignment: .leading, spacing: 10) {
                Group {
                    if hidden { Text.shell("Trip or event") } else { Text(verbatim: trip.definition.name) }
                }
                .font(.title2.weight(.semibold))
                .accessibilityAddTraits(.isHeader)
                NativeOverviewDateRange(period: trip.definition.dates).font(.subheadline)
                if let daysUntilStart {
                    Text.shell("\(daysUntilStart) days to start").font(.title3.bold())
                } else {
                    Text.shell("View trip or event").font(.headline)
                }
            }
            .padding(.trailing, dynamicTypeSize.isAccessibilitySize ? 0 : 88)
            .padding(16)
            .frame(maxWidth: .infinity, minHeight: 132, alignment: .topLeading)
            .foregroundStyle(pale)
            .background(Color(prefix + "CoverDeep", bundle: .module))
            .overlay(alignment: .bottomTrailing) {
                if !dynamicTypeSize.isAccessibilitySize {
                    Image("plane", bundle: SummaryChip.glyphBundle)
                        .font(.system(size: 104)).foregroundStyle(pale)
                        .offset(x: 12, y: 24).accessibilityHidden(true)
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 18))
        }
    }
#endif
