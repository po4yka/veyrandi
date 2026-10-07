import Foundation
import Testing
import VeyrandiCore

struct StatisticalComparisonTests {
    func contract(
        _ fixture: AnalyticsFixture, income: StatisticalIncomeBasis = .net,
        population: PopulationBasis = .adult
    ) throws -> StatisticalMetricContract {
        try StatisticalMetricContract(
            scope: StatisticalMetricScope(
                definition: ComparisonDefinition(
                    metric: .income, geography: "US", population: population,
                    referenceYear: 2026, reportingCurrency: .usd), period: fixture.range(0, 364),
                vintage: "2026-release-1"),
            meaning: StatisticalMetricMeaning(
                incomeBasis: income, cohort: "all adults", components: ["disposable"],
                priceBasis: "nominal 2026 USD", normalization: "annual"), unit: .money(.usd))
    }
    func variant(
        _ fixture: AnalyticsFixture, metric: ComparisonMetric = .income, geography: String = "US",
        referenceYear: Int = 2026, vintage: String = "2026-release-1", income: StatisticalIncomeBasis = .net,
        cohort: String = "all adults", components: Set<String> = ["disposable"],
        priceBasis: String = "nominal 2026 USD", normalization: String = "annual",
        unit: NumericUnit = .money(.usd)
    ) throws -> StatisticalMetricContract {
        try StatisticalMetricContract(
            scope: StatisticalMetricScope(
                definition: ComparisonDefinition(
                    metric: metric, geography: geography, population: .adult,
                    referenceYear: referenceYear, reportingCurrency: .usd), period: fixture.range(0, 364),
                vintage: vintage),
            meaning: StatisticalMetricMeaning(
                incomeBasis: income, cohort: cohort, components: components,
                priceBasis: priceBasis, normalization: normalization), unit: unit)
    }

    func gaps(
        _ fixture: AnalyticsFixture, selected: StatisticalMetricContract, reference: StatisticalMetricContract
    ) throws -> [String] {
        let distribution = try EmpiricalDistribution(observations: [
            WeightedDistributionValue(value: .one, weight: .one)
        ])
        let value = try StatisticalSelectedValue(
            contract: selected, value: ExactQuantity(value: .one, unit: .money(.usd)))
        return try StatisticalComparisonEngine.compare(
            context: fixture.context, current: fixture.context.basis,
            selected: value, reference: (reference, .empirical(distribution))
        ).gaps
    }

    @Test func anIncompatibleContractNamesTheFirstDifferingField() throws {
        let fixture = try AnalyticsFixture()
        let base = try variant(fixture)
        #expect(
            try gaps(fixture, selected: variant(fixture, geography: "DE"), reference: base)
                == ["incompatible metric contract: geography"])
        #expect(
            try gaps(fixture, selected: variant(fixture, vintage: "2025", priceBasis: "real"), reference: base)
                == ["incompatible metric contract: vintage"])
        #expect(
            try gaps(fixture, selected: variant(fixture, referenceYear: 2025), reference: base)
                == ["incompatible metric contract: reference year"])
        #expect(
            try gaps(fixture, selected: variant(fixture, income: .gross), reference: base)
                == ["incompatible metric contract: income basis"])
        #expect(
            try gaps(fixture, selected: variant(fixture, cohort: "retired"), reference: base)
                == ["incompatible metric contract: cohort"])
        #expect(
            try gaps(fixture, selected: variant(fixture, components: ["market"]), reference: base)
                == ["incompatible metric contract: components"])
        #expect(
            try gaps(fixture, selected: variant(fixture, priceBasis: "real"), reference: base)
                == ["incompatible metric contract: price basis"])
        #expect(
            try gaps(fixture, selected: variant(fixture, normalization: "monthly"), reference: base)
                == ["incompatible metric contract: normalization"])
        #expect(
            try gaps(fixture, selected: variant(fixture, metric: .consumption, income: .notApplicable), reference: base)
                == ["incompatible metric contract: metric"])
    }

    @Test func contractIdentityTextIsVisibleAndTrimmed() throws {
        let fixture = try AnalyticsFixture()
        #expect(throws: DomainValidationError.self) { try variant(fixture, vintage: "   ") }
        #expect(throws: DomainValidationError.self) { try variant(fixture, cohort: " \n") }
        #expect(throws: DomainValidationError.self) { try variant(fixture, components: ["disposable", "  "]) }
        #expect(throws: DomainValidationError.self) { try variant(fixture, priceBasis: "\t") }
        #expect(throws: DomainValidationError.self) { try variant(fixture, normalization: " ") }
        let padded = try variant(
            fixture, vintage: " 2026-release-1 ", cohort: " all adults\n", components: [" disposable "])
        #expect(padded == (try variant(fixture)))
        #expect(padded.meaning.cohort == "all adults")
        #expect(padded.meaning.components == ["disposable"])
        #expect(padded.scope.vintage == "2026-release-1")
    }

    @Test func theIncomeBasisMatchesTheMetric() throws {
        let fixture = try AnalyticsFixture()
        #expect(throws: DomainValidationError.self) { try variant(fixture, income: .notApplicable) }
        #expect(throws: DomainValidationError.self) {
            try variant(fixture, metric: .netWealth, income: .net)
        }
        #expect(throws: DomainValidationError.self) {
            try variant(fixture, metric: .consumption, income: .gross)
        }
        _ = try variant(fixture, income: .gross)
        _ = try variant(fixture, income: .net)
        _ = try variant(fixture, metric: .consumption, income: .notApplicable)
        _ = try variant(fixture, metric: .netWealth, income: .notApplicable)
    }

    @Test func aTransformCannotConvertOneMetricIntoAnother() throws {
        let fixture = try AnalyticsFixture()
        let income = try variant(fixture, income: .gross)
        let wealth = try variant(fixture, metric: .netWealth, income: .notApplicable)
        let workTime = try variant(fixture, metric: .workTime, income: .notApplicable, unit: .duration(.hour))
        #expect(throws: DomainValidationError.self) {
            try StatisticalApprovedTransform(
                source: income, target: wealth, factor: .one, authorization: "synthetic")
        }
        #expect(throws: DomainValidationError.self) {
            try StatisticalApprovedTransform(
                source: income, target: workTime, factor: fixture.rational("0.5"), authorization: "synthetic")
        }
        #expect(throws: DomainValidationError.self) {
            try StatisticalApprovedTransform(
                source: workTime, target: income, factor: fixture.rational("0.5"), authorization: "synthetic")
        }
        let net = try variant(fixture, income: .net)
        let transform = try StatisticalApprovedTransform(
            source: income, target: net, factor: fixture.rational("0.8"), authorization: "synthetic")
        #expect(try transform.factor == fixture.rational("0.8"))
    }

    @Test func populationDisplayBoundsRoundOutward() throws {
        let fixture = try AnalyticsFixture()
        let definition = try contract(fixture)
        let distribution = try EmpiricalDistribution(
            observations: ["10", "20", "30", "40"].map {
                try WeightedDistributionValue(value: fixture.rational($0), weight: .one)
            })
        let selected = try StatisticalSelectedValue(
            contract: definition,
            value: ExactQuantity(value: fixture.rational("20"), unit: .money(.usd)))
        let comparison = try StatisticalComparisonEngine.compare(
            context: fixture.context, current: fixture.context.basis,
            selected: selected, reference: (definition, .empirical(distribution)))
        let population = try StatisticalPopulationCount(
            contract: definition,
            count: RationalInterval(lower: fixture.rational("10"), upper: fixture.rational("10")))
        let result = try PopulationReachEngine.evaluate(
            context: fixture.context, current: fixture.context.basis,
            comparison: comparison, population: population)
        #expect(try result.value?.exactBounds.lower == fixture.rational("2.5"))
        #expect(try result.value?.displayBounds.lower == fixture.rational("2"))
        #expect(try result.value?.displayBounds.upper == fixture.rational("3"))
    }
    func thresholdComparison(
        _ fixture: AnalyticsFixture, selected value: String, context: FinancialCalculationContext? = nil,
        reference: StatisticalMetricContract? = nil
    ) throws -> (StatisticalMetricContract, FinancialCalculationResult<StatisticalComparison>) {
        let definition = try contract(fixture)
        let distribution = try ThresholdDistribution(thresholds: [
            DistributionThreshold(
                value: fixture.rational("20000"),
                below: RationalInterval(lower: fixture.rational("0.60"), upper: fixture.rational("0.60"))),
            DistributionThreshold(
                value: fixture.rational("100000"),
                below: RationalInterval(lower: fixture.rational("0.70"), upper: fixture.rational("0.70"))),
        ])
        let selected = try StatisticalSelectedValue(
            contract: definition, value: ExactQuantity(value: fixture.rational(value), unit: .money(.usd)))
        let comparison = try StatisticalComparisonEngine.compare(
            context: context ?? fixture.context, current: fixture.context.basis,
            selected: selected, reference: (definition, .thresholds(distribution)))
        return (definition, comparison)
    }

    @Test func populationReachKeepsTheReasonOfAnUnavailableComparison() throws {
        let fixture = try AnalyticsFixture()
        let (definition, comparison) = try thresholdComparison(fixture, selected: "100001")
        #expect(comparison.gaps == ["unsupported distribution tail"])
        let population = try StatisticalPopulationCount(
            contract: definition,
            count: RationalInterval(lower: fixture.rational("10"), upper: fixture.rational("10")))
        let result = try PopulationReachEngine.evaluate(
            context: fixture.context, current: fixture.context.basis, comparison: comparison,
            population: population)
        #expect(result.value == nil)
        #expect(result.gaps == ["unsupported distribution tail"])
    }

    @Test func populationReachNamesAContextMismatch() throws {
        let fixture = try AnalyticsFixture()
        let other = try FinancialCalculationContext(
            basis: fixture.context.basis, cutoff: fixture.day.adding(days: 1), reportingCurrency: .usd)
        let (definition, comparison) = try thresholdComparison(fixture, selected: "60000", context: other)
        let population = try StatisticalPopulationCount(
            contract: definition,
            count: RationalInterval(lower: fixture.rational("10"), upper: fixture.rational("10")))
        let result = try PopulationReachEngine.evaluate(
            context: fixture.context, current: fixture.context.basis, comparison: comparison,
            population: population)
        #expect(result.value == nil)
        #expect(result.gaps == ["unmatched calculation context"])
    }

    @Test func populationReachNamesAPopulationContractMismatch() throws {
        let fixture = try AnalyticsFixture()
        let (_, comparison) = try thresholdComparison(fixture, selected: "60000")
        let population = try StatisticalPopulationCount(
            contract: contract(fixture, population: .household),
            count: RationalInterval(lower: fixture.rational("10"), upper: fixture.rational("10")))
        let result = try PopulationReachEngine.evaluate(
            context: fixture.context, current: fixture.context.basis, comparison: comparison,
            population: population)
        #expect(result.value == nil)
        #expect(result.gaps == ["unmatched population"])
    }

    @Test func populationDisplayBoundsUseTheDisplayQuantum() throws {
        let fixture = try AnalyticsFixture()
        let (definition, comparison) = try thresholdComparison(fixture, selected: "60000")
        let population = try StatisticalPopulationCount(
            contract: definition,
            count: RationalInterval(lower: fixture.rational("10000"), upper: fixture.rational("10000")),
            displayQuantum: fixture.rational("400"))
        let result = try PopulationReachEngine.evaluate(
            context: fixture.context, current: fixture.context.basis, comparison: comparison,
            population: population)
        #expect(try result.value?.exactBounds.lower == fixture.rational("6000"))
        #expect(try result.value?.exactBounds.upper == fixture.rational("7000"))
        #expect(try result.value?.displayBounds.lower == fixture.rational("6000"))
        #expect(try result.value?.displayBounds.upper == fixture.rational("7200"))
    }

    @Test func incomeCannotHaveAHourUnit() throws {
        let fixture = try AnalyticsFixture()
        let valid = try contract(fixture)
        #expect(throws: DomainValidationError.self) {
            try StatisticalMetricContract(scope: valid.scope, meaning: valid.meaning, unit: .duration(.hour))
        }
    }

    @Test func grossHouseholdAndNetIndividualCannotBeCompared() throws {
        let fixture = try AnalyticsFixture()
        let selectedContract = try contract(fixture, income: .gross, population: .household)
        let referenceContract = try contract(fixture)
        let distribution = try EmpiricalDistribution(observations: [
            WeightedDistributionValue(value: .one, weight: .one)
        ])
        let selected = try StatisticalSelectedValue(
            contract: selectedContract,
            value: ExactQuantity(value: .one, unit: .money(.usd)))
        let result = try StatisticalComparisonEngine.compare(
            context: fixture.context, current: fixture.context.basis,
            selected: selected, reference: (referenceContract, .empirical(distribution)))
        #expect(result.value == nil)
        #expect(result.gaps == ["incompatible metric contract: population"])
    }

    @Test func approvedTransformationRetainsExactFactorAndAuthority() throws {
        let fixture = try AnalyticsFixture()
        let selectedContract = try contract(fixture, income: .gross, population: .household)
        let referenceContract = try contract(fixture)
        let distribution = try EmpiricalDistribution(
            observations: ["1", "2", "3"].map {
                try WeightedDistributionValue(value: fixture.rational($0), weight: .one)
            })
        let transform = try StatisticalApprovedTransform(
            source: selectedContract, target: referenceContract,
            factor: fixture.rational("0.5"), authorization: "explicit selected-series transform")
        let selected = try StatisticalSelectedValue(
            contract: selectedContract,
            value: ExactQuantity(value: fixture.rational("4"), unit: .money(.usd)))
        let result = try StatisticalComparisonEngine.compare(
            context: fixture.context, current: fixture.context.basis,
            selected: selected, reference: (referenceContract, .empirical(distribution)), transform: transform)
        #expect(result.value?.transform == transform)
        #expect(
            try result.value?.position.below.lower == ExactRational(numerator: .one, denominator: ExactDecimal("3")))
    }

    @Test func savedBandRequiresNumericBounds() throws {
        let fixture = try AnalyticsFixture()
        #expect(throws: DomainValidationError.self) {
            try FactResult(value: .money(fixture.money("10")), precision: .band)
        }
    }

    @Test func typedSavedBoundsAndUnknownPublicationAreRetained() throws {
        let fixture = try AnalyticsFixture()
        let bounds = try QuantityInterval(
            lower: ExactQuantity(value: fixture.rational("0.25"), unit: .scalar),
            upper: ExactQuantity(value: fixture.rational("0.5"), unit: .scalar))
        let fact = try FactResult(value: .interval(bounds), precision: .band)
        #expect(fact.value == .interval(bounds))
        #expect(throws: DomainValidationError.self) { try FactResult(value: .interval(bounds), precision: .point) }
        let provenance = try StatisticalProvenance(
            publisher: "synthetic", seriesID: "income", releaseRevision: "1",
            publishedAt: nil, observedAt: Date(timeIntervalSince1970: 100))
        #expect(provenance.publishedAt == nil)
    }

    @Test func savedExactAssetCannotLeakAnotherSpaceReference() throws {
        let fixture = try AnalyticsFixture()
        let metadata = try RecordMetadata(
            spaceID: fixture.context.basis.spaceID, createdAt: Date(timeIntervalSince1970: 0))
        let value = ExactQuantity(value: .one, unit: .asset(.init(spaceID: SpaceID(), id: .init())))
        let fact = try FactResult(value: .exact(value), precision: .point)
        #expect(throws: DomainValidationError.self) {
            try SavedFact(
                metadata: metadata, profile: .init(spaceID: metadata.spaceID, id: .init()),
                snapshot: .init(spaceID: metadata.spaceID, id: .init()), result: fact)
        }
    }

}
