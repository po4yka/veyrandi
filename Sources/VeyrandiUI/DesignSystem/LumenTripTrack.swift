#if os(iOS)
    import SwiftUI

    /// The spent-of-planned track of a trip card on its cover color (overview-visual-foundation.md, Trips).
    /// The fill is the spent part of the plan. During the trip, a tick marks today in the trip dates: the
    /// person compares the spent part with the passed part of the trip. The values are geometry only; the
    /// figures carry the amounts. The fill grows once when the track appears and settles to a new value;
    /// Reduce Motion fades the fill in and changes it without growth.
    struct LumenTripTrack: View {
        /// The spent part of the plan, in 0...1.
        let fraction: Double
        /// The passed part of the trip dates, in 0...1; `nil` before and after the trip.
        var today: Double?
        /// The ink of the fill and the tick.
        let ink: Color
        /// The cover color behind the track; it cuts the tick out of the fill.
        let ground: Color
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @Environment(\.colorSchemeContrast) private var contrast
        @State private var appeared = false
        private let height: CGFloat = 8
        private let tickOverhang: CGFloat = 5

        var body: some View {
            let shown = min(1, max(0, fraction))
            GeometryReader { geometry in
                let width = geometry.size.width
                let fill = width * (reduceMotion || appeared ? shown : 0)
                ZStack(alignment: .leading) {
                    Capsule().fill(ink.opacity(contrast == .increased ? 0.4 : 0.24)).frame(height: height)
                    // A spent part shorter than the round cap keeps the cap, so a small spend still shows.
                    // Reduce Motion gives a new value a new fill identity, so the change is a cross-fade.
                    Capsule().fill(ink)
                        .frame(width: max(height, fill), height: height)
                        .opacity(fill > 0 && (appeared || !reduceMotion) ? 1 : 0)
                        .id(reduceMotion ? shown : 0)
                        .transition(.opacity)
                    if let today {
                        // A ring of the cover color cuts the tick out of the fill.
                        Capsule().fill(ink)
                            .frame(width: 3, height: height + 2 * tickOverhang - 3)
                            .padding(1.5)
                            .background(ground, in: Capsule())
                            .offset(x: min(width - 6, max(0, width * today - 3)))
                            .id(reduceMotion ? today : 0)
                            .transition(.opacity)
                    }
                }
                .frame(maxHeight: .infinity)
            }
            .frame(height: height + 2 * tickOverhang)
            .animation(reduceMotion ? Motion.fade : Motion.settle(Motion.long), value: appeared)
            .animation(reduceMotion ? Motion.fade : Motion.settle(), value: fraction)
            .onAppear { appeared = true }
            .accessibilityHidden(true)
        }
    }
#endif
