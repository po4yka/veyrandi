public import SwiftUI

public struct LumenLightField: View {
    let mood: LumenMood
    let seed: CGPoint
    let time: Double
    let top: Double
    let reach: Double
    let crown: Double
    let base: Double
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.displayScale) private var displayScale

    public init(
        mood: LumenMood, seed: CGPoint, time: Double, top: Double, reach: Double, crown: Double, base: Double
    ) {
        self.mood = mood
        self.seed = seed
        self.time = time
        self.top = top
        self.reach = reach
        self.crown = crown
        self.base = base
    }

    public var body: some View {
        let stops = zip(mood.stops, mood.limits(colorScheme)).map { $0.opacity($1) }
        Rectangle().fill(.white)
            .colorEffect(
                ShaderLibrary.bundle(.presentation).lumenAurora(
                    .float(time), .color(stops[0]), .color(stops[1]), .color(stops[2]),
                    .float2(seed), .float(top), .float(reach), .float(crown), .float(base),
                    .float(displayScale)))
    }
}
