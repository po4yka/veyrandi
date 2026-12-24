#if os(iOS)
    import SwiftUI

    struct NativeMiddleEastTone {
        let light: Color
        let base: Color
        let shade: Color
        let dark: Color
    }

    extension NativeCountryInk {
        var middleEastSand: NativeMiddleEastTone {
            NativeMiddleEastTone(
                light: pale.mix(with: accent, by: 0.28), base: pale.mix(with: accent, by: 0.46),
                shade: stone.mix(with: accent, by: 0.46), dark: ridge.mix(with: accent, by: 0.36))
        }

        var middleEastClay: NativeMiddleEastTone {
            NativeMiddleEastTone(
                light: roof.mix(with: pale, by: 0.42), base: roof.mix(with: pale, by: 0.12),
                shade: roof.mix(with: deep, by: 0.26), dark: roof.mix(with: deep, by: 0.54))
        }

        var middleEastChalk: NativeMiddleEastTone {
            NativeMiddleEastTone(light: pale, base: haze, shade: stone, dark: slope)
        }

        var middleEastSlate: NativeMiddleEastTone {
            NativeMiddleEastTone(light: stone, base: slope, shade: mid, dark: ridge)
        }

        var middleEastGreen: NativeMiddleEastTone {
            NativeMiddleEastTone(
                light: leaf.mix(with: pale, by: 0.24), base: leaf, shade: leaf.mix(with: deep, by: 0.34),
                dark: leaf.mix(with: deep, by: 0.6))
        }
    }

    struct NativeMiddleEastFace {
        let left: SIMD3<Double>
        let right: SIMD3<Double>

        func spot(_ along: Double, _ down: Double) -> (Double, Double) {
            let edge = left + (right - left) * along
            return (edge.x, edge.y + (edge.z - edge.y) * down)
        }

        func shape(_ points: [(Double, Double)]) -> Path {
            .polygon(points.map { spot($0.0, $0.1) })
        }

        func box(_ frame: SIMD4<Double>) -> Path {
            shape([
                (frame.x, frame.y), (frame.x + frame.z, frame.y), (frame.x + frame.z, frame.y + frame.w),
                (frame.x, frame.y + frame.w),
            ])
        }

        func boxes(_ frames: [SIMD4<Double>]) -> Path {
            Path { path in for frame in frames { path.addPath(box(frame)) } }
        }

        func arch(_ frame: SIMD4<Double>, rise: Double) -> Path {
            let crown = (0...12).map { step -> (Double, Double) in
                let angle = Double.pi * Double(step) / 12
                return (frame.x + frame.z * (1 - cos(angle)) / 2, frame.y + rise * (1 - sin(angle)))
            }
            return shape(
                [(frame.x, frame.y + frame.w)] + crown + [(frame.x + frame.z, frame.y + frame.w)])
        }

        func arches(_ frame: SIMD4<Double>, count: Int, fill: Double, rise: Double) -> Path {
            let step = frame.z / Double(count)
            return Path { path in
                for index in 0..<count {
                    let start = frame.x + step * (Double(index) + (1 - fill) / 2)
                    path.addPath(arch([start, frame.y, step * fill, frame.w], rise: rise))
                }
            }
        }
    }

    extension GraphicsContext {
        func middleEastInside(_ path: Path, _ color: Color, _ draw: (GraphicsContext) -> Void) {
            fill(path, with: .color(color))
            var inner = self
            inner.clip(to: path)
            draw(inner)
        }

        func middleEastRound(_ base: SIMD4<Double>, flare: Double, _ tone: NativeMiddleEastTone) {
            let half = base.z / 2, dip = base.z * 0.09, bottom = base.y + base.w
            let body = Path { path in
                path.move(to: CGPoint(x: base.x - half, y: base.y))
                path.addQuadCurve(
                    to: CGPoint(x: base.x - half - flare, y: bottom),
                    control: CGPoint(x: base.x - half, y: base.y + base.w * 0.7))
                path.addQuadCurve(
                    to: CGPoint(x: base.x + half + flare, y: bottom), control: CGPoint(x: base.x, y: bottom + dip * 2))
                path.addQuadCurve(
                    to: CGPoint(x: base.x + half, y: base.y),
                    control: CGPoint(x: base.x + half, y: base.y + base.w * 0.7))
                path.addQuadCurve(
                    to: CGPoint(x: base.x - half, y: base.y), control: CGPoint(x: base.x, y: base.y + dip * 2))
            }
            middleEastInside(body, tone.base) { inner in
                let lift = base.y - 2, tall = base.w + dip * 2 + 4
                inner.fill(.box(base.x - half - flare, lift, half * 0.5 + flare, tall), with: .color(tone.light))
                inner.fill(.box(base.x + half * 0.2, lift, half + flare, tall), with: .color(tone.shade))
                inner.fill(.box(base.x + half * 0.68, lift, half + flare, tall), with: .color(tone.dark))
            }
        }

        func middleEastRing(_ base: SIMD4<Double>, count: Int, _ tone: NativeMiddleEastTone) {
            for index in 0..<count {
                let angle = Double.pi * (Double(index) + 0.5) / Double(count)
                let wide = base.z / Double(count) * 1.36 * max(sin(angle), 0.62) * 0.74
                let center = base.x - cos(angle) * base.z / 2, top = base.y + sin(angle) * base.z * 0.09 - base.w
                let color = index * 5 < count ? tone.light : index * 5 < count * 3 ? tone.base : tone.shade
                fill(
                    .middleEastArch([center - wide / 2, top, wide, base.w + 1.4], rise: base.w * 0.7),
                    with: .color(color))
            }
        }
    }
#endif
