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
            let review: NativeSubscriptionPrepared
            do {
                review = try NativeSubscriptionPreparation.prepare(
                    .init(
                        proposed: proposed, original: original, operationID: UUID(), cutoff: today,
                        timeZoneIdentifier: TimeZone.current.identifier),
                    read: read, deviceID: ledger.deviceID, at: instant)
            } catch {
                NativeFailureLog.record("Prepare subscription quick save", error)
                return false
            }
            let submission = NativeSubscriptionSubmission(ledger: ledger)
            guard submission.prepare(review) else { return false }
            await submission.submit(at: instant)
            return submission.saved
        }

        static func answerUsage(
            _ plan: SubscriptionPlan, inUse: Bool, ledger: NativeLedgerSession, today: FinancialDate, at instant: Date
        ) async -> Bool {
            let proposed: SubscriptionPlan
            do {
                let profile = try plan.subscription.profile.with(usage: .some(.init(inUse: inUse, day: today)))
                proposed = try NativeSubscriptionEditing.profile(plan, profile: profile, at: instant)
            } catch {
                NativeFailureLog.record("Prepare subscription usage answer", error)
                return false
            }
            return await save(proposed, original: plan, ledger: ledger, today: today, at: instant)
        }
    }
#endif
