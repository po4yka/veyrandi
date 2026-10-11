import Testing
import VeyrandiCore

/// F612: the report-exclusion choice of a draft review and of a matched rule reaches the accepted event.
@Suite struct AcceptedAnnotationsTests {
    @Test(arguments: [
        (reviewExcludes: false, ruleExcludes: false, excluded: false),
        (reviewExcludes: true, ruleExcludes: false, excluded: true),
        (reviewExcludes: false, ruleExcludes: true, excluded: true),
        (reviewExcludes: true, ruleExcludes: true, excluded: true),
    ])
    func explicitExclusionWins(reviewExcludes: Bool, ruleExcludes: Bool, excluded: Bool) {
        let details = DraftReviewDetails(note: "Shared dinner", excludedFromReports: reviewExcludes)
        let rule = RuleAction(excludedFromReports: ruleExcludes)
        let annotations = details.annotations(applying: rule)
        #expect(annotations.excludedFromReports == excluded)
        #expect(annotations.note == "Shared dinner")
    }

    @Test func aReviewWithoutAMatchedRuleKeepsItsOwnChoice() {
        #expect(DraftReviewDetails(excludedFromReports: true).annotations().excludedFromReports)
        #expect(!DraftReviewDetails().annotations().excludedFromReports)
        #expect(!DraftReviewDetails().annotations(applying: nil).excludedFromReports)
    }

    @Test func theReviewedPlaceReachesTheAcceptedEvent() throws {
        let fixture = try LedgerFixture()
        let place = ScopedReference<Place>(spaceID: fixture.metadata.spaceID, id: .init())
        let details = DraftReviewDetails(associations: .init(place: place))
        #expect(details.annotations().place == place)
        #expect(DraftReviewDetails().annotations().place == nil)
    }

    @Test func aRuleExcludesAnEventThatTheReviewLeftIncluded() throws {
        let fixture = try LedgerFixture()
        let rules = [
            try ClassificationRule(
                metadata: fixture.metadata, rank: 1, conditions: [], action: .init(excludedFromReports: true)),
            try ClassificationRule(
                metadata: fixture.metadata, rank: 2, conditions: [], action: .init(excludedFromReports: false)),
        ]
        let matched = try ClassificationRule.resolveMatched(rules)
        #expect(DraftReviewDetails().annotations(applying: matched).excludedFromReports)
    }
}
