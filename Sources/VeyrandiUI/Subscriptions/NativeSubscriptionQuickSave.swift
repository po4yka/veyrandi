#if os(iOS)
    import Foundation
    import VeyrandiApplication
    import VeyrandiCore

    @MainActor
    enum NativeSubscriptionQuickSave {
        static func save(
            _ proposed: SubscriptionPlan, original: SubscriptionPlan?, ledger: NativeLedgerSession,
            today: FinancialDate, at instant: Date
        ) async -> Bool {
            guard let read = ledger.financialRead else { return false }
            guard
                let review = try? NativeSubscriptionPreparation.prepare(
                    .init(
                        proposed: proposed, original: original, operationID: UUID(), cutoff: today,
                        timeZoneIdentifier: TimeZone.current.identifier),
                    read: read, deviceID: ledger.deviceID, at: instant)
            else { return false }
            let submission = NativeSubscriptionSubmission(ledger: ledger)
            guard submission.prepare(review) else { return false }
            await submission.submit(at: instant)
            return submission.saved
        }

        static func answerUsage(
            _ plan: SubscriptionPlan, inUse: Bool, ledger: NativeLedgerSession, today: FinancialDate, at instant: Date
        ) async -> Bool {
            guard
                let profile = try? plan.subscription.profile.with(usage: .some(.init(inUse: inUse, day: today))),
                let proposed = try? NativeSubscriptionEditing.profile(plan, profile: profile, at: instant)
            else { return false }
            return await save(proposed, original: plan, ledger: ledger, today: today, at: instant)
        }
    }
#endif
