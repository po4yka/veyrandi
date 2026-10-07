extension ObligationCalendar {
    static func validateExpansion(
        rule: RecurrenceRule, terms: [AnchoredRecurrenceTerms], existing: [Occurrence],
        overrides: [CalendarOverride], limit: Int
    ) throws {
        guard (1...100000).contains(limit) else { throw DomainValidationError.outOfRange("calendar slot limit") }
        try PlanningValidation.unique(terms.map { $0.terms.id })
        guard Set(terms.map { $0.terms.id }) == Set(rule.terms.map(\.id)) else {
            throw DomainValidationError.missingReference("recurrence terms")
        }
        for entry in terms {
            try entry.terms.metadata.require(spaceID: rule.metadata.spaceID)
            guard entry.anchor <= entry.terms.effective.start else {
                throw DomainValidationError.outOfRange("recurrence anchor")
            }
        }
        let ordered = terms.filter { $0.terms.metadata.state.hasFinancialEffect }
            .sorted { $0.terms.effective.start < $1.terms.effective.start }
        for pair in zip(ordered, ordered.dropFirst()) where pair.0.terms.effective.end >= pair.1.terms.effective.start {
            throw DomainValidationError.invalidValue("overlapping recurrence terms")
        }
        try Occurrence.validateUniqueSlots(existing)
        var economicSlots: Set<FinancialDate> = []
        for occurrence in existing {
            try occurrence.metadata.require(spaceID: rule.metadata.spaceID)
            guard occurrence.key.rule.id == rule.id else {
                throw DomainValidationError.missingReference("occurrence rule")
            }
            guard occurrence.metadata.state.hasFinancialEffect else { continue }
            guard economicSlots.insert(occurrence.key.slot).inserted else {
                throw DomainValidationError.duplicateIdentity
            }
        }
        try validateOverrides(overrides, rule: rule, terms: terms)
    }

    /// An override belongs to the nominal slot of its rule. The terms reference in its key is provenance only.
    static func validateOverrides(
        _ overrides: [CalendarOverride], rule: RecurrenceRule, terms: [AnchoredRecurrenceTerms]
    ) throws {
        for override in overrides {
            try override.key.rule.require(spaceID: rule.metadata.spaceID)
            guard override.key.rule.id == rule.id else { throw DomainValidationError.missingReference("override rule") }
            guard !override.skipped || (override.dueDate == nil && override.amount == nil) else {
                throw DomainValidationError.invalidValue("skipped override")
            }
            try override.amount?.requirePositive()
        }
        try PlanningValidation.unique(overrides.map(\.key.slot))
        let generators = terms.filter { $0.terms.metadata.state.hasFinancialEffect }
        for override in overrides {
            let slotWindow = try FinancialDateRange(start: override.key.slot, end: override.key.slot)
            let generated = try generators.contains {
                try calendarDates(entry: $0, window: slotWindow, limit: 1) == [override.key.slot]
            }
            guard generated else { throw DomainValidationError.invalidValue("override nominal slot") }
        }
    }
}
