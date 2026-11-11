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
        private var phase: SystemSurfaceDisplay.TripPhase {
            Self.phase(trip.definition.dates, today: NativeFinancialDay.from(referenceDate ?? Date()))
        }

        /// The hero of the cover: the days to the start, the day of the trip, or, after it, the route to the page.
        static func phase(_ dates: FinancialDateRange, today: FinancialDate?) -> SystemSurfaceDisplay.TripPhase {
            guard let today else { return .ended }
            return SystemSurfaceDisplay.tripPhase(dates, on: today)
        }

        var body: some View {
            VStack(alignment: .leading, spacing: 10) {
                Group {
                    if hidden { Text.shell("Trip or event") } else { Text(verbatim: trip.definition.name) }
                }
                .font(.title2.weight(.semibold))
                .accessibilityAddTraits(.isHeader)
                NativeOverviewDateRange(period: trip.definition.dates).font(.subheadline)
                switch phase {
                case .upcoming(let days): Text.shell("\(days) days to start").font(.title3.bold())
                case .inProgress(let day, let count): Text.shell("Day \(day) of \(count)").font(.title3.bold())
                case .ended: Text.shell("View trip or event").font(.headline)
                }
            }
            .padding(.trailing, dynamicTypeSize.isAccessibilitySize ? 0 : 52)
            .padding(16)
            .frame(maxWidth: .infinity, minHeight: 132, alignment: .topLeading)
            .foregroundStyle(pale)
            .background(Color(prefix + "CoverDeep", bundle: .module))
            .overlay(alignment: .topTrailing) {
                if !dynamicTypeSize.isAccessibilitySize {
                    NativeCoverSticker(mid: Color(prefix + "CoverMid", bundle: .module))
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 18))
        }
    }
#endif
