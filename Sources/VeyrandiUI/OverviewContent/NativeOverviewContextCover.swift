#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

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

    struct NativeOverviewContextCover: View {
        let trip: NativeOverviewTrip
        var framed = true
        @Environment(\.nativePalette) private var palette
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(\.dynamicTypeSize) private var dynamicTypeSize
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        private var phase: SystemSurfaceDisplay.TripPhase {
            Self.phase(trip.definition.dates, today: NativeFinancialDay.from(referenceDate ?? Date()))
        }

        static func phase(_ dates: FinancialDateRange, today: FinancialDate?) -> SystemSurfaceDisplay.TripPhase {
            guard let today else { return .ended }
            return SystemSurfaceDisplay.tripPhase(dates, on: today)
        }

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

        private func roll(_ value: Int) -> ContentTransition {
            reduceMotion ? .opacity : .numericText(value: Double(value))
        }
    }
#endif
