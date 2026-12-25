import CoreGraphics
import Foundation
import VeyrandiCore

struct NativeChargeCluster: Equatable, Sendable {
    struct Charge: Sendable {
        let id: String
        let subscriptionID: EntityID<Subscription>
        let name: String
        let amount: Double
    }

    struct Disc: Equatable, Sendable, Identifiable {
        let id: String
        let subscriptionID: EntityID<Subscription>
        let initial: String
        let center: CGPoint
        let radius: CGFloat
    }

    static let bead: CGFloat = 0.14
    static let gap: CGFloat = 0.1

    let discs: [Disc]

    var reach: CGFloat { discs.map { hypot($0.center.x, $0.center.y) + $0.radius }.max() ?? 0 }

    static func make(_ months: [[Charge]]) -> [NativeChargeCluster] {
        let largest = months.joined().map(\.amount).max() ?? 0
        var packed: [[CGFloat]: [CGPoint]] = [:]
        return months.map { charges in
            let ordered = charges.sorted {
                ($1.amount, $0.subscriptionID.rawValue.uuidString, $0.id)
                    < ($0.amount, $1.subscriptionID.rawValue.uuidString, $1.id)
            }
            let radii: [CGFloat] = ordered.map { largest > 0 ? max(bead, sqrt(CGFloat($0.amount / largest))) : bead }
            let centers = packed[radii] ?? pack(radii)
            packed[radii] = centers
            return NativeChargeCluster(
                discs: ordered.indices.map { index in
                    Disc(
                        id: ordered[index].id, subscriptionID: ordered[index].subscriptionID,
                        initial: String(ordered[index].name.prefix(1)), center: centers[index], radius: radii[index])
                })
        }
    }

    static func scale(_ clusters: [NativeChargeCluster], ring: CGFloat) -> CGFloat {
        let reach = clusters.map(\.reach).max() ?? 0
        return min(ring * 0.3, reach > 0 ? (ring / 2 - 2) / reach : .infinity)
    }

    static func pack(_ radii: [CGFloat]) -> [CGPoint] {
        var placed: [Circle] = []
        for radius in radii.map({ $0 + gap / 2 }) {
            let spot = spots(for: radius, beside: placed).filter { spot in
                !placed.contains { $0.distance(to: spot) < $0.radius + radius - 1e-6 }
            }
            .min { hypot($0.x, $0.y) < hypot($1.x, $1.y) - 1e-6 }
            placed.append(Circle(center: spot ?? .zero, radius: radius))
        }
        let left = placed.map { $0.center.x - $0.radius }.min() ?? 0
        let right = placed.map { $0.center.x + $0.radius }.max() ?? 0
        let top = placed.map { $0.center.y - $0.radius }.min() ?? 0
        let bottom = placed.map { $0.center.y + $0.radius }.max() ?? 0
        return placed.map { CGPoint(x: $0.center.x - (left + right) / 2, y: $0.center.y - (top + bottom) / 2) }
    }

    private struct Circle {
        let center: CGPoint
        let radius: CGFloat

        func distance(to point: CGPoint) -> CGFloat { hypot(center.x - point.x, center.y - point.y) }
    }

    private static func spots(for radius: CGFloat, beside placed: [Circle]) -> [CGPoint] {
        guard let first = placed.first else { return [.zero] }
        guard placed.count > 1 else {
            return [CGPoint(x: first.center.x + first.radius + radius, y: first.center.y)]
        }
        return placed.indices.flatMap { index in
            placed[(index + 1)...].flatMap { touching(placed[index], $0, radius: radius) }
        }
    }

    private static func touching(_ one: Circle, _ other: Circle, radius: CGFloat) -> [CGPoint] {
        let near = one.radius + radius
        let far = other.radius + radius
        let span = one.distance(to: other.center)
        guard span > 0, span <= near + far else { return [] }
        let along = (span * span + near * near - far * far) / (2 * span)
        let rise = near * near - along * along
        guard rise >= 0 else { return [] }
        let unit = CGPoint(x: (other.center.x - one.center.x) / span, y: (other.center.y - one.center.y) / span)
        let foot = CGPoint(x: one.center.x + along * unit.x, y: one.center.y + along * unit.y)
        let offset = sqrt(rise)
        return [
            CGPoint(x: foot.x + offset * unit.y, y: foot.y - offset * unit.x),
            CGPoint(x: foot.x - offset * unit.y, y: foot.y + offset * unit.x),
        ]
    }
}
