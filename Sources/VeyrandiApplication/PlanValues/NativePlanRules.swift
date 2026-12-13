import VeyrandiCore

enum NativePlanRules {
    static func validate(_ plan: NativePlan) throws {
        try NativeRecordChecks.name(plan.name)
        try NativeRecordChecks.text(plan.note, maximumLength: 1000)
        try plan.estimate.map(NativeRecordChecks.notNegative)
        try validateStructure(plan)
        guard plan.wishlist == nil || plan.kind == .purchase, plan.updatedAt >= plan.createdAt else {
            throw DomainValidationError.invalidState("plan")
        }
    }
}
