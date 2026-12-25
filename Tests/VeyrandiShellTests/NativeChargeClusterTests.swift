import CoreGraphics
import Testing
import VeyrandiCore

@testable import VeyrandiUI

struct NativeChargeClusterTests {
    private let music = EntityID<Subscription>()
    private let insurance = EntityID<Subscription>()

    private func charge(_ owner: EntityID<Subscription>, _ amount: Double, id: String) -> NativeChargeCluster.Charge {
        .init(id: id, subscriptionID: owner, name: "Music", amount: amount)
    }

    @Test func theAreaOfADiscFollowsItsAmountAcrossTheYear() throws {
        let clusters = NativeChargeCluster.make([
            [charge(music, 4, id: "1"), charge(insurance, 16, id: "2")], [charge(music, 4, id: "3")],
        ])
        #expect(clusters[0].discs.map(\.id) == ["2", "1"])
        #expect(clusters[0].discs.map(\.radius) == [1, 0.5])
        #expect(clusters[1].discs.map(\.radius) == [0.5])
        #expect(clusters[1].discs.map(\.center) == [.zero])
        #expect(clusters[1].discs[0].initial == "M")
    }

    @Test func aSmallOrFreeChargeKeepsAVisibleBead() {
        let clusters = NativeChargeCluster.make([[charge(insurance, 1200, id: "1"), charge(music, 1, id: "2")]])
        #expect(clusters[0].discs.map(\.radius) == [1, NativeChargeCluster.bead])
        let free = NativeChargeCluster.make([[charge(music, 0, id: "1")], []])
        #expect(free[0].discs.map(\.radius) == [NativeChargeCluster.bead])
        #expect(free[1].discs.isEmpty)
    }

    @Test func thePackedDiscsNeverOverlapAndStayInsideTheRing() {
        let amounts: [Double] = [12.99, 4.99, 2.99, 21, 9.99, 7.5, 1.99, 0]
        let busy = (0..<32).map { charge(EntityID(), amounts[$0 % amounts.count], id: "\($0)") }
        let clusters = NativeChargeCluster.make([busy, Array(busy.prefix(3))])
        let discs = clusters[0].discs
        #expect(discs.count == 32)
        for (index, disc) in discs.enumerated() {
            for other in discs[(index + 1)...] {
                let distance = hypot(disc.center.x - other.center.x, disc.center.y - other.center.y)
                #expect(distance >= disc.radius + other.radius)
            }
        }
        let scale = NativeChargeCluster.scale(clusters, ring: 56)
        #expect(clusters.allSatisfy { $0.reach * scale <= 26.0001 })
        #expect(NativeChargeCluster.scale([.init(discs: [])], ring: 56) == 56 * 0.3)
    }
}
