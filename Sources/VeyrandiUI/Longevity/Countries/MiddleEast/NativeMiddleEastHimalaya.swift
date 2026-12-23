#if os(iOS)
    import SwiftUI

    extension GraphicsContext {
        func middleEastFlags(_ ink: NativeCountryInk, from start: CGPoint, to end: CGPoint, sag: Double, count: Int) {
            func spot(_ part: Double) -> CGPoint {
                CGPoint(
                    x: start.x + (end.x - start.x) * part,
                    y: start.y + (end.y - start.y) * part + sag * 4 * part * (1 - part))
            }
            middleEastLine(ink.ridge, 0.7, (0...12).map { (spot(Double($0) / 12).x, spot(Double($0) / 12).y) })
            let colors = [ink.mid, ink.pale, ink.roof, ink.leaf, ink.accent]
            for index in 0..<count {
                let place = spot((Double(index) + 0.8) / (Double(count) + 0.6))
                middleEastBoxes(colors[index % 5], [[place.x - 1.6, place.y, 3.2, 3.8]])
            }
        }
    }
#endif
