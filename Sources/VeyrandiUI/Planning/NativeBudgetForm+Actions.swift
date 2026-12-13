#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    extension NativeBudgetForm {
        func reviewAgain() async {
            guard let fresh = input.startingFreshReviewIfAvailable() else { invalid = true; return }
            if let submission, !(await submission.reviewAgain()) { return }
            guard await recovery?.discard() == true else { return }
            input = fresh; invalid = false
            if let rawContent {
                let model = NativePlanningDraftSession(ledger: ledger)
                recovery = model
                await model.start(content: rawContent, locale: inputLocale)
            }
        }
        func save() {
            guard !busy else { return }
            focused = nil; nameDisplay.reset()
            do {
                let model = submission ?? NativePlanningSubmission<NativeBudgetPrepared>(ledger: ledger)
                guard model.ledger === ledger else { invalid = true; return }
                submission = model
                if prepared == nil {
                    guard let read = ledger.financialRead, let amounts else { invalid = true; return }
                    input.cycle = effectiveCycle(input)
                    let review = try NativeBudgetPreparation.prepare(
                        input, amounts: amounts, read: read,
                        deviceID: ledger.deviceID, at: ledger.now())
                    guard model.prepare(review) else { invalid = true; return }
                }
                focused = nil; invalid = false
                Task {
                    guard let recovery, let review = model.pending else { invalid = true; return }
                    if let rawContent { recovery.updateInput(rawContent) }
                    guard await recovery.stage(review.command, expectedBasis: review.expectedBasis, at: ledger.now())
                    else {
                        invalid = true; return
                    }
                    await model.submit(at: ledger.now())
                    guard model.saved else { return }
                    await recovery.finishAccepted()
                }
            } catch { invalid = true }
        }

        func moneyField(_ title: LocalizedStringKey, text: Binding<String>, identifier: String) -> some View {
            NativeBudgetMoneyField(
                label: Text.shell(title), text: text, identifier: identifier, focused: $focused,
                typedFields: $typedFields)
        }

        func date(_ path: WritableKeyPath<NativeBudgetInput, FinancialDate>) -> Binding<Date> {
            Binding(
                get: { NativeFinancialDay.display(input[keyPath: path]) ?? ledger.now() },
                set: { value in
                    let parts = Calendar(identifier: .gregorian).dateComponents([.year, .month, .day], from: value)
                    guard let year = parts.year, let month = parts.month, let day = parts.day else { return }
                    guard let date = FinancialDate.ifValid(year: year, month: month, day: day) else { return }
                    input[keyPath: path] = date
                })
        }
    }

#endif
