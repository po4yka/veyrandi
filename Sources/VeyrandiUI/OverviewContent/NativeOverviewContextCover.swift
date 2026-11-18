#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// The three cover colors of the palette (DESIGN.md section 9): the deep ground, the mid sticker, the pale ink.
    enum NativeContextCoverColor: String {
        case deep = "CoverDeep"
        case mid = "CoverMid"
        case pale = "CoverPale"

        func color(_ palette: NativePalette) -> Color {
            Color(
                ShellTint.assetName(for: palette).replacingOccurrences(of: "Tint", with: "") + rawValue, bundle: .module
            )
        }
    }

    /// The same cover identifies a context on Overview and its native detail. The trip page shows it as a solid
    /// block in the deep cover color. The trip card shows it in the system ink on the Lumen trip ground, with the
    /// same sticker, so the card belongs to the Overview page in light and in dark mode.
    struct NativeOverviewContextCover: View {
        let trip: NativeOverviewTrip
        /// The trip page shows the cover on its own deep color; the trip card draws one color for the cover and
        /// its cost part.
        var framed = true
        @Environment(\.nativePalette) private var palette
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(\.dynamicTypeSize) private var dynamicTypeSize
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        private var phase: SystemSurfaceDisplay.TripPhase {
            Self.phase(trip.definition.dates, today: NativeFinancialDay.from(referenceDate ?? Date()))
        }

        /// The hero of the cover: the days to the start, the day of the trip, or, after it, the route to the page.
        static func phase(_ dates: FinancialDateRange, today: FinancialDate?) -> SystemSurfaceDisplay.TripPhase {
            guard let today else { return .ended }
            return SystemSurfaceDisplay.tripPhase(dates, on: today)
        }

        /// The trip page keeps the plain phrase on its deep cover, and an accessibility text size keeps one text
        /// size; the trip card leads the phrase with its number.
        private var leadsWithNumber: Bool { !framed && !dynamicTypeSize.isAccessibilitySize }

        var body: some View {
            VStack(alignment: .leading, spacing: framed ? 10 : 4) {
                Group {
                    if hidden { Text.shell("Trip or event") } else { Text(verbatim: trip.definition.name) }
                }
                .font(framed ? .title2.weight(.semibold) : .title3.weight(.semibold))
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
                NativeOverviewDateRange(period: trip.definition.dates).font(.subheadline)
                    .foregroundStyle(framed ? AnyShapeStyle(.foreground) : AnyShapeStyle(Lumen.secondaryInk))
                Group {
                    switch phase {
                    case .upcoming(let days):
                        if leadsWithNumber {
                            LumenTripCountdown(phrase: "\(days) days to start", value: days)
                        } else {
                            Text.shell("\(days) days to start").font(.title2.bold()).contentTransition(roll(days))
                        }
                    case .inProgress(let day, let count):
                        if leadsWithNumber {
                            LumenTripCountdown(phrase: "Day \(day) of \(count)", value: day)
                        } else {
                            Text.shell("Day \(day) of \(count)").font(.title2.bold()).contentTransition(roll(day))
                        }
                    case .ended: Text.shell("View trip or event").font(.headline)
                    }
                }
                .monospacedDigit()
                // The phrase wraps at a large text size; it is never cut.
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, framed ? 4 : 8)
                .animation(reduceMotion ? Motion.fade : Motion.settle(), value: phase)
            }
            .padding(.trailing, dynamicTypeSize.isAccessibilitySize ? 0 : 52)
            .padding(16)
            .frame(maxWidth: .infinity, minHeight: framed ? 132 : nil, alignment: .topLeading)
            .foregroundStyle(framed ? NativeContextCoverColor.pale.color(palette) : Color.primary)
            .overlay(alignment: .topTrailing) {
                if !dynamicTypeSize.isAccessibilitySize {
                    NativeCoverSticker(mid: NativeContextCoverColor.mid.color(palette))
                }
            }
            .background(framed ? NativeContextCoverColor.deep.color(palette) : .clear)
            .clipShape(RoundedRectangle(cornerRadius: framed ? Lumen.innerRadius : 0, style: .continuous))
        }

        /// The countdown and the trip day roll; Reduce Motion changes them with a fade.
        private func roll(_ value: Int) -> ContentTransition {
            reduceMotion ? .opacity : .numericText(value: Double(value))
        }
    }
#endif
