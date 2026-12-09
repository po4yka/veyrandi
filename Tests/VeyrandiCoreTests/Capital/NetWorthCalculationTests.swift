import Foundation
import Testing
import VeyrandiCore

struct NetWorthCalculationTests {
    @Test func excessiveEconomicInputFailsInsteadOfPartialTotal() throws {
        let metadata = try RecordMetadata(spaceID: SpaceID(), createdAt: Date(timeIntervalSince1970: 0))
        let context = try CapitalCalculationFixture.context(
            metadata: metadata, cutoff: CapitalCalculationFixture.date())
        let positions = try (0..<4097).map { index in
            try EconomicPosition(
                identity: "position-\(index)", spaceID: metadata.spaceID, kind: .ownedAsset,
                value: MoneyCalculations.quantity(Money("0", currency: .usd)))
        }
        #expect(throws: DomainValidationError.self) {
            try NetWorthEngine.evaluate(positions, context: context, currentBasis: context.basis)
        }
    }
}

extension NetWorthCalculationTests {
    @Test func linkedLiabilityCountsOnceAndMissingValueStaysUnknown() throws {
        let metadata = try RecordMetadata(spaceID: SpaceID(), createdAt: Date(timeIntervalSince1970: 0))
        let context = try CapitalCalculationFixture.context(
            metadata: metadata, cutoff: CapitalCalculationFixture.date())
        let positions = try [
            EconomicPosition(
                identity: "cash", spaceID: metadata.spaceID, kind: .signedCash,
                value: MoneyCalculations.quantity(Money("100", currency: .usd))),
            EconomicPosition(
                identity: "card", spaceID: metadata.spaceID, kind: .signedCash,
                value: MoneyCalculations.quantity(Money("-30", currency: .usd))),
            EconomicPosition(
                identity: "card", spaceID: metadata.spaceID, kind: .liability,
                value: MoneyCalculations.quantity(Money("30", currency: .usd))),
            EconomicPosition(
                identity: "goal", spaceID: metadata.spaceID, kind: .goal,
                value: MoneyCalculations.quantity(Money("1000", currency: .usd))),
        ]
        let result = try NetWorthEngine.evaluate(positions, context: context, currentBasis: context.basis)
        #expect(result.value?.knownTotal.value == ExactRational(try ExactDecimal("70")))
        #expect(result.value?.identities.count == 2)
        let missing = try EconomicPosition(
            identity: "property", spaceID: metadata.spaceID, kind: .ownedAsset, value: nil)
        let partial = try NetWorthEngine.evaluate(positions + [missing], context: context, currentBasis: context.basis)
        #expect(partial.value?.missingIdentities == ["property"])
        #expect(!partial.gaps.isEmpty)
        let conflict = try EconomicPosition(
            identity: "card", spaceID: metadata.spaceID, kind: .liability,
            value: MoneyCalculations.quantity(Money("31", currency: .usd)))
        #expect(throws: DomainValidationError.self) {
            try NetWorthEngine.evaluate(positions + [conflict], context: context, currentBasis: context.basis)
        }
    }
}

extension NetWorthCalculationTests {
    @Test func identityResolvedByOneRepresentationIsNotMissing() throws {
        let metadata = try RecordMetadata(spaceID: SpaceID(), createdAt: Date(timeIntervalSince1970: 0))
        let context = try CapitalCalculationFixture.context(
            metadata: metadata, cutoff: CapitalCalculationFixture.date())
        let positions = try [
            EconomicPosition(identity: "card", spaceID: metadata.spaceID, kind: .signedCash, value: nil),
            EconomicPosition(
                identity: "card", spaceID: metadata.spaceID, kind: .liability,
                value: MoneyCalculations.quantity(Money("30", currency: .usd))),
        ]
        let result = try NetWorthEngine.evaluate(positions, context: context, currentBasis: context.basis)
        #expect(result.value?.knownTotal.value == ExactRational(try ExactDecimal("-30")))
        #expect(result.value?.identities == ["card"])
        #expect(result.value?.missingIdentities.isEmpty == true)
        #expect(result.gaps.isEmpty)
    }
}
