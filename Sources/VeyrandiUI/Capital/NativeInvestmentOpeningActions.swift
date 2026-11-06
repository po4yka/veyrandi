#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    extension NativeInvestmentOpeningForm {
        func advance() async {
            guard !busy, !ledger.isSaving, !ledger.isLoading else { return }
            busy = true; defer { busy = false }
            if pending == nil {
                guard let opening = parsed, let read = ledger.financialRead else { return }
                guard sameAuthority(read.basis) else { failed = true; return }
                do {
                    let instant = NativeFinancialDay.instant(referenceDate)
                    pending = try NativeInvestmentOpeningPreparation.prepare(
                        input, opening: opening, read: read, deviceID: ledger.deviceID, at: instant)
                    preparedAt = instant
                    originalAccount = input.source.position.account.flatMap { reference in
                        read.ledger.accounts.first { $0.id == reference.id }
                    }
                    failed = false; focused = nil
                } catch DomainValidationError.invalidState("investment opening has retained history") {
                    failed = true; unsupported = true
                } catch DomainValidationError.invalidState("investment opening has corporate history") {
                    failed = true; unsupported = true
                } catch { failed = true }
            }
            guard let pending, let preparedAt else { return }
            if !retained {
                retained =
                    await ledger.retainReviewedCommand(
                        pending.command, expectedBasis: pending.expectedBasis, at: preparedAt) != nil
                failed = !retained
                return
            }
            saved = await ledger.commit(
                pending.command, expectedBasis: pending.expectedBasis, at: NativeFinancialDay.instant(referenceDate))
            failed = !saved; unknown = !saved && ledger.failure == .unknownOutcome
        }
        func discard(close: Bool) async {
            guard !busy else { return }
            if let pending {
                let outcome = await ledger.abandonReviewedCommand(
                    operationID: pending.command.identity.operationID,
                    payloadDigest: pending.command.identity.payloadDigest, expectedBasis: pending.expectedBasis)
                switch outcome {
                case .saved: saved = true; return
                case .blocked: failed = true; unknown = true; return
                case .discarded: self.pending = nil; retained = false; preparedAt = nil
                }
            }
            failed = false; unknown = false; unsupported = false
            if close { dismiss(); return }
            guard let read = ledger.financialRead, sameAuthority(read.basis),
                let source = read.ledger.capital.holdings.first(where: { $0.position.id == input.source.position.id }),
                let cutoff = NativeFinancialDay.current(referenceDate)
            else { failed = true; return }
            let old = input
            input = .init(source: source, cutoff: cutoff, timeZoneIdentifier: TimeZone.current.identifier)
            input.currency = old.currency; input.account = old.account; input.date = old.date
            input.costPolicy = old.costPolicy
        }
        private func sameAuthority(_ basis: CalculationReadBasis) -> Bool {
            basis.spaceID == sourceBasis.spaceID && basis.storeID == sourceBasis.storeID
                && basis.principal == sourceBasis.principal && basis.accessRevision == sourceBasis.accessRevision
        }
    }
#endif
