#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    extension NativeInvestmentMetadataForm {
        func advance() async {
            guard !busy, !ledger.isSaving, !ledger.isLoading else { return }
            busy = true; defer { busy = false }
            if pending == nil {
                guard let read = ledger.financialRead, sameAuthority(read.basis) else { failed = true; return }
                do {
                    let instant = ledger.now()
                    pending = try NativeInvestmentMetadataPreparation.prepare(
                        input, read: read, deviceID: ledger.deviceID, at: instant)
                    preparedAt = instant; failed = false; incompatiblePrecision = false; focused = nil
                } catch DomainValidationError.outOfRange("asset quantity precision") {
                    incompatiblePrecision = true; failed = true; return
                } catch { failed = true; return }
            }
            guard let pending, let preparedAt else { return }
            if !retained {
                retained =
                    await ledger.retainReviewedCommand(
                        pending.command, expectedBasis: pending.expectedBasis, at: preparedAt) != nil
                failed = !retained
                return
            }
            saved = await ledger.commit(pending.command, expectedBasis: pending.expectedBasis, at: ledger.now())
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
            failed = false; unknown = false; incompatiblePrecision = false
            if close { dismiss(); return }
            guard let read = ledger.financialRead, sameAuthority(read.basis),
                let source = read.ledger.capital.assets.first(where: { $0.asset.id == input.source.asset.id })
            else { failed = true; return }
            let old = input
            input = .init(source: source)
            input.name = old.name; input.symbol = old.symbol; input.unitName = old.unitName
            input.quantityPrecision = old.quantityPrecision; input.manualFreshnessDays = old.manualFreshnessDays
        }
        var scopeChanged: Bool {
            guard let basis = ledger.financialRead?.basis else { return false }
            return !sameAuthority(basis)
        }
        private func sameAuthority(_ basis: CalculationReadBasis) -> Bool {
            basis.spaceID == sourceBasis.spaceID && basis.storeID == sourceBasis.storeID
                && basis.principal == sourceBasis.principal && basis.accessRevision == sourceBasis.accessRevision
        }
    }
#endif
