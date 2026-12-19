#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    extension NativeEntryForm {
        var saveReason: LocalizedStringKey? {
            guard !entry.busy, let draft = entry.draft, draft.prepared == nil else { return nil }
            if draft.source == nil { return hiddenCause("Choose an account to save.", "native.entry.account") }
            if draft.kind == .transfer, draft.destination == nil {
                return hiddenCause("Choose the To account to save.", "native.entry.destination")
            }
            if entry.categoryNeedsReview {
                return hiddenCause("Check the category to save.", "native.entry.category.conflict")
            }
            guard parsedAmounts == nil else { return nil }
            if draft.amountText.isEmpty { return hiddenCause("Enter an amount to save.", "native.entry.amount") }
            if amountInvalid { return nil }
            guard draft.kind == .transfer else { return "Check the amounts to save." }
            return hiddenCause("Check the amounts to save.", "native.entry.received")
        }

        private func hiddenCause(_ reason: LocalizedStringKey, _ field: String) -> LocalizedStringKey? {
            visibleCauses.contains(field) ? nil : reason
        }

        func tracking(_ field: String) -> NativeEntryCauseVisibility {
            NativeEntryCauseVisibility(field: field, visible: $visibleCauses)
        }
    }

    struct NativeEntryCauseVisibility: ViewModifier {
        let field: String
        @Binding var visible: Set<String>

        func body(content: Content) -> some View {
            content.onScrollVisibilityChange(threshold: 0.5) { shown in
                if shown { visible.insert(field) } else { visible.remove(field) }
            }
        }
    }
#endif
