import Testing
import VeyrandiCore

struct LongevityEngineTests {
    @Test func anUnrepresentableOpenAgeEstimateIsUnavailable() throws {
        let result = try LongevityEngine.estimate(
            profile: LongevityFixture.profile(age: 99), tables: [LongevityFixture.table(openRate: 1e-20)],
            models: [], on: LongevityFixture.day())
        #expect(result == .failure(.ageOutsideTable))
    }

    private func estimate(
        _ profile: LongevityProfile?, table: LifeTable? = nil, models: [LongevityModel] = []
    ) throws -> Result<LongevityEstimate, LongevityGap> {
        LongevityEngine.estimate(
            profile: profile, tables: [try table ?? LongevityFixture.table()], models: models,
            on: try LongevityFixture.day())
    }

    private func years(_ estimate: LongevityEstimate) -> [Int] {
        [estimate.lowYears, estimate.medianYears, estimate.highYears]
    }

    @Test func openClassUsesTheSourceDeathRateAtEachLaterAge() throws {
        let table = try LongevityFixture.table()
        #expect(table.openAge == 100)
        for age in [100, 101, 110, 140] {
            #expect((table.probability(at: age) * 10_000).rounded() == 2592)
        }
        let result = try estimate(LongevityFixture.profile(age: 95)).get()
        #expect(result.extensionAge == 100)
    }

    @Test func youngProfileThatStaysBelowTheOpenClassHasNoExtension() throws {
        let table = try LongevityFixture.table(probabilities: Array(repeating: 0.2, count: 100))
        #expect(try estimate(LongevityFixture.profile(age: 20), table: table).get().extensionAge == nil)
    }

    @Test func profileNearTheMaximumEntryAgeContinuesBeyondIt() throws {
        let result = try estimate(LongevityFixture.profile(age: 109)).get()
        #expect(years(result) == [1, 3, 8])
        #expect(try estimate(LongevityFixture.profile(age: 110)).get().medianYears == 3)
    }

    @Test(arguments: [nil, Double.nan, .infinity, 0, -0.3])
    func openClassWithoutAUsableDeathRateGivesNoTable(rate: Double?) {
        #expect(throws: DomainValidationError.self) { try LongevityFixture.table(openRate: rate) }
    }

    @Test(arguments: [0.0, 1.0, -0.1, 1.2, Double.nan])
    func probabilityOutsideTheOpenIntervalGivesNoTable(probability: Double) {
        #expect(throws: DomainValidationError.self) { try LongevityFixture.table(probabilities: [0.01, probability]) }
    }

    @Test func incompleteTermsRecordGivesNoTable() {
        #expect(throws: DomainValidationError.self) {
            try LifeTableTerms(source: "Synthetic source", sourceURL: "", terms: "T", termsURL: "U", termsRead: "D")
        }
    }

    @Test func factorWithoutAVerifiedCoefficientIsNotOffered() throws {
        #expect(LongevityEngine.offeredLevels(table: try LongevityFixture.table(), models: []).isEmpty)
    }

    @Test func relativeRiskWithoutCalibrationIsRejected() throws {
        let table = try LongevityFixture.table()
        let ratio = try LongevityFixture.model(calibrated: false)
        #expect(!ratio.isEnabled(for: table))
        #expect(LongevityEngine.offeredLevels(table: table, models: [ratio]).isEmpty)
        let stated = LongevityFixture.profile(age: 40, levels: [.smoking: "current"])
        let adjusted = try estimate(stated, models: [ratio]).get()
        let population = try estimate(LongevityFixture.profile(age: 40)).get()
        #expect(years(adjusted) == years(population))
        #expect(adjusted.models.isEmpty)
    }

    @Test func modelForAnotherTableIsRejected() throws {
        let table = try LongevityFixture.table()
        #expect(try !LongevityFixture.model(version: "OTHER-2020").isEnabled(for: table))
        #expect(try !LongevityFixture.model(country: "BB").isEnabled(for: table))
        #expect(try !LongevityFixture.model().isEnabled(for: LongevityFixture.table(choice: .female)))
        #expect(try LongevityFixture.model().isEnabled(for: table))
    }

    @Test func unvalidatedCombinationUsesThePopulationProbability() throws {
        let models = [
            try LongevityFixture.model(levels: [.smoking: "current"]),
            try LongevityFixture.model(levels: [.bodyMass: "30 to 35"]),
        ]
        let both = LongevityFixture.profile(age: 40, levels: [.smoking: "current", .bodyMass: "30 to 35"])
        let result = try estimate(both, models: models).get()
        #expect(years(result) == years(try estimate(LongevityFixture.profile(age: 40)).get()))
        #expect(result.models.isEmpty)
        #expect(result.unadjustedAges.first == 40)
        #expect(result.unadjustedAges.count == result.highYears)
    }

    @Test func coefficientRecordWithoutACitationIsNotLoaded() {
        #expect(throws: DomainValidationError.self) { try LongevityFixture.model(citation: "") }
    }

    @Test func factorWithNoCoefficientForTheCountryIsNotOffered() throws {
        let china = try LongevityFixture.table(country: "CN")
        let models = [try LongevityFixture.model(country: "US"), try LongevityFixture.model(country: "GB")]
        #expect(LongevityEngine.offeredLevels(table: china, models: models)[.smoking] == nil)
        let stated = LongevityFixture.profile(age: 40, country: "CN", levels: [.smoking: "current"])
        let result = try estimate(stated, table: china, models: models).get()
        let population = try estimate(LongevityFixture.profile(age: 40, country: "CN"), table: china).get()
        #expect(years(result) == years(population))
    }

    @Test func calibratedLevelIsOffered() throws {
        let offered = LongevityEngine.offeredLevels(
            table: try LongevityFixture.table(), models: [try LongevityFixture.model()])
        #expect(offered == [.smoking: ["current"]])
    }

    @Test func multiplierIsOneOutsideTheCoefficientAges() throws {
        let table = try LongevityFixture.table(probabilities: Array(repeating: 0.05, count: 100), openRate: 0.05)
        let model = try LongevityFixture.model(ages: 25...79)
        let stated = LongevityFixture.profile(age: 70, levels: [.smoking: "current"])
        let result = try estimate(stated, table: table, models: [model]).get()
        var alive = 1.0
        var expected: [Int] = []
        for year in 1...200 {
            let age = 70 + year - 1
            alive *= 1 - LongevityEngine.adjusted(table.probability(at: age), multiplier: age <= 79 ? 2 : 1)
            for threshold in [0.9, 0.5, 0.1] where expected.count < 3 && alive <= threshold {
                if expected.count == [0.9, 0.5, 0.1].firstIndex(of: threshold) { expected.append(year) }
            }
        }
        #expect(years(result) == expected)
        #expect(result.unadjustedAges.first == 80)
        #expect(result.models == [model])
    }

    @Test func noStatedFactorGivesTheBaselineTable() throws {
        #expect(LongevityEngine.adjusted(0.010, multiplier: 1) == 0.010)
        let models = [try LongevityFixture.model()]
        let result = try estimate(LongevityFixture.profile(age: 40), models: models).get()
        #expect(result.models.isEmpty)
        #expect(result.unadjustedAges.isEmpty)
        #expect(years(result) == years(try estimate(LongevityFixture.profile(age: 40)).get()))
    }

    @Test func oneStatedFactorAdjustsTheProbability() throws {
        #expect((LongevityEngine.adjusted(0.010, multiplier: 2) * 10_000).rounded() == 199)
        let stated = LongevityFixture.profile(age: 40, levels: [.smoking: "current"])
        let result = try estimate(stated, models: [try LongevityFixture.model()]).get()
        #expect(result.medianYears < (try estimate(LongevityFixture.profile(age: 40)).get().medianYears))
        #expect(!result.limitApplied)
    }

    @Test func multiplierAboveTheLimitUsesFive() throws {
        let model = try LongevityFixture.model(multiplier: 6)
        #expect(model.limitedMultiplier == 5)
        let stated = LongevityFixture.profile(age: 40, levels: [.smoking: "current"])
        let result = try estimate(stated, models: [model]).get()
        let five = try estimate(stated, models: [try LongevityFixture.model(multiplier: 5)]).get()
        #expect(result.limitApplied)
        #expect(years(result) == years(five))
    }

    @Test func multiplierBelowTheLimitUsesOneHalf() throws {
        let model = try LongevityFixture.model(multiplier: 0.4)
        #expect(model.limitedMultiplier == 0.5)
        let stated = LongevityFixture.profile(age: 40, levels: [.smoking: "current"])
        let half = try estimate(stated, models: [try LongevityFixture.model(multiplier: 0.5)]).get()
        #expect(years(try estimate(stated, models: [model]).get()) == years(half))
    }

    @Test func multiplierOutsideTheLimitsWithoutLimitValidationIsRejected() throws {
        let model = try LongevityFixture.model(multiplier: 6, coversLimits: false)
        #expect(try !model.isEnabled(for: LongevityFixture.table()))
    }

    @Test func estimateIsAMedianWithAGroupRange() throws {
        let result = try LongevityFixture.rangeEstimate()
        #expect(years(result) == [30, 40, 50])
        #expect(result.age == 30)
    }

    @Test func sameProfileAndTableGiveTheSameEstimate() throws {
        #expect(try LongevityFixture.rangeEstimate() == LongevityFixture.rangeEstimate())
    }

    @Test func noProfileGivesNoEstimate() throws {
        #expect(try estimate(nil) == .failure(.noProfile))
    }

    @Test func countryWithoutATableGivesNoEstimate() throws {
        #expect(try estimate(LongevityFixture.profile(age: 40, country: "ZZ")) == .failure(.unsupportedCountry))
        #expect(try estimate(LongevityFixture.profile(age: 40, choice: .male)) == .failure(.unsupportedCountry))
    }

    @Test(arguments: [-1, 111])
    func ageOutsideTheTableGivesNoEstimate(age: Int) throws {
        #expect(try estimate(LongevityFixture.profile(age: age)) == .failure(.ageOutsideTable))
    }

    @Test func choicesAreTheTablesOfTheCountry() throws {
        let tables = [try LongevityFixture.table(choice: .female), try LongevityFixture.table(choice: .male)]
        #expect(LongevityEngine.choices(for: "AA", tables: tables) == [.female, .male])
        #expect(LongevityEngine.choices(for: "ZZ", tables: tables).isEmpty)
    }

    @Test func ageUsesTheFirstOfJulyAsTheBirthday() throws {
        let profile = LongevityProfile(country: "AA", birthYear: 1990, choice: .combined)
        #expect(profile.age(on: try FinancialDate(year: 2026, month: 7, day: 1)) == 36)
        #expect(profile.age(on: try FinancialDate(year: 2026, month: 6, day: 30)) == 35)
    }
}
