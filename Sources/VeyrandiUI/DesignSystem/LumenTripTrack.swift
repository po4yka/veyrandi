#if os(iOS)
    import SwiftUI

    /// The spent-of-planned track of a trip card (overview-visual-foundation.md, Trips). The fill is the spent
    /// part of the plan: ink that gets brighter to its head, as the lit threads of the hero current do. A spend over
    /// the plan fills the track in the overspend color. During the trip, a tick marks today in the trip dates:
    /// a fill that ends before the tick shows spending behind the calendar. The values are geometry only; the
    /// figures carry the amounts. The fill grows once when the track appears and settles to a new value;
    /// Reduce Motion fades the fill in and changes it without growth.
    struct LumenTripTrack: View {
        /// The spent part of the plan, in 0...1.
        let fraction: Double
        /// The passed part of the trip dates, in 0...1; `nil` before and after the trip.
        var today: Double?
        /// The spend is more than the plan.
        var over = false
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @Environment(\.colorSchemeContrast) private var contrast
        @State private var appeared = false
        private let height: CGFloat = 10
        private let tickOverhang: CGFloat = 5

        var body: some View {
            let shown = min(1, max(0, fraction))
            let ink = over ? Lumen.overspend : Color.primary
            GeometryReader { geometry in
                let width = geometry.size.width
                let fill = width * (reduceMotion || appeared ? shown : 0)
                let tick = today.map { min(width - 7, max(0, width * $0 - 3.5)) }
                ZStack(alignment: .leading) {
                    ZStack(alignment: .leading) {
                        Capsule().fill(Color.primary.opacity(contrast == .increased ? 0.3 : 0.12))
                            .frame(height: height)
                        // A spent part shorter than the round cap keeps the cap, so a small spend still shows.
                        // Reduce Motion gives a new value a new fill identity, so the change is a cross-fade.
                        Capsule()
                            .fill(
                                LinearGradient(
                                    colors: [ink.opacity(contrast == .increased ? 1 : 0.55), ink],
                                    startPoint: .leading, endPoint: .trailing)
                            )
                            .frame(width: max(height, fill), height: height)
                            .opacity(fill > 0 && (appeared || !reduceMotion) ? 1 : 0)
                            .id(reduceMotion ? shown : 0)
                            .transition(.opacity)
                        if let tick {
                            // The gap around the tick is cut out of the track and the fill.
                            Capsule().frame(width: 7, height: height + 2 * tickOverhang)
                                .offset(x: tick)
                                .blendMode(.destinationOut)
                                .id(reduceMotion ? today : nil)
                                .transition(.opacity)
                        }
                    }
                    .compositingGroup()
                    if let tick {
                        Capsule().fill(Color.primary)
                            .frame(width: 3, height: height + 2 * tickOverhang)
                            .offset(x: tick + 2)
                            .id(reduceMotion ? today : nil)
                            .transition(.opacity)
                    }
                }
                .frame(maxHeight: .infinity)
            }
            .frame(height: height + 2 * tickOverhang)
            .animation(reduceMotion ? Motion.fade : Motion.settle(Motion.long), value: appeared)
            .animation(reduceMotion ? Motion.fade : Motion.settle(), value: fraction)
            .animation(reduceMotion ? Motion.fade : Motion.settle(), value: today)
            .onAppear { appeared = true }
            .accessibilityHidden(true)
        }
    }
#endif
