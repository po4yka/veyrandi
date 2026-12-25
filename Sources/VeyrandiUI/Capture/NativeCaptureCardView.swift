#if os(iOS)
    import SwiftUI
    import UIKit
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeCaptureCardView: View {
        @Bindable var session: NativeCaptureSession
        let card: NativeCaptureCard
        let today: FinancialDate
        let openForm: (NativeEntryDraft, @escaping @MainActor () -> Void) -> Void
        let tint: Color
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden

        @State private var showingSource = false
        @Environment(\.accessibilityReduceMotion) private var reduceMotion

        var body: some View {
            Section {
                toggle
                if !hidden {
                    LumenPicker(selection: categoryBinding) {
                        Text.shell("No category").tag(Optional<EntityID<VeyrandiCore.Category>>.none)
                        ForEach(categories, id: \.id) { category in
                            Text(verbatim: NativeNameMask.name(category.name, hidden: hidden)).tag(
                                Optional(category.id))
                        }
                    } label: {
                        Text.shell("Category")
                    }
                    .disabled(session.busy || session.isLocked(card))
                }
                ForEach(issues, id: \.self) { issue in
                    Label {
                        Text.shell(message(issue))
                    } icon: {
                        Image(systemName: "exclamationmark.circle")
                    }
                    .font(Font.allo(.footnote))
                }
                if let duplicate = session.duplicate(of: card) { duplicateBlock(duplicate) }
                actions
            }
        }

        private var toggle: some View {
            Toggle(isOn: checked) {
                VStack(alignment: .leading, spacing: 2) {
                    if card.item.name.isEmpty {
                        Text.shell("No description").foregroundStyle(Lumen.secondaryInk)
                    } else {
                        Text(verbatim: hidden ? NativeRecordLine.masked(card.item.name) : card.item.name)
                    }
                    HStack(spacing: 6) {
                        amount
                        Text(verbatim: "·").foregroundStyle(Lumen.secondaryInk).accessibilityHidden(true)
                        Text(verbatim: day).foregroundStyle(Lumen.secondaryInk)
                        if !hidden, card.item.kind == .income {
                            Text.shell("Income").foregroundStyle(Lumen.secondaryInk)
                        }
                        if card.planned {
                            Text.shell("Planned").foregroundStyle(Lumen.secondaryInk)
                        }
                    }
                    .font(Font.allo(.subheadline))
                }
            }
            .disabled(money == nil || session.needsDecision(card) || session.busy)
            .accessibilityIdentifier("native.capture.card.\(card.id.uuidString)")
        }

        private func duplicateBlock(_ duplicate: NativeCaptureDuplicate) -> some View {
            VStack(alignment: .leading, spacing: 4) {
                if duplicate.isEarlierDraft {
                    Text.shell("Possible duplicate of an earlier draft")
                } else {
                    let record = NativeRecordLine.text(
                        duplicate.name, duplicate.date, duplicate.amount, hidden: hidden, locale: locale)
                    Text.shell("Possible duplicate: \(record)")
                }
                Button {
                    session.keepBoth(card)
                } label: {
                    Text.shell("Keep both")
                }
                .buttonStyle(.actionCapsule)
                .accessibilityIdentifier("native.capture.keepBoth.\(card.id.uuidString)")
            }
            .font(Font.allo(.footnote))
        }

        private var actions: some View {
            VStack(alignment: .leading) {
                if NativeCaptureReview.canPlan(card) || card.item.issues.contains(.invoice) {
                    answers.disabled(session.busy || session.isLocked(card))
                }
                DisclosureGroup {
                    if !hidden, !card.item.quote.isEmpty { sourceExcerpt }
                    edits.disabled(session.busy || session.isLocked(card))
                } label: {
                    Text.shell("Source and corrections")
                }
            }
        }

        private var answers: some View {
            HStack {
                if NativeCaptureReview.canPlan(card) {
                    Button {
                        session.planCard(card, today: today)
                    } label: {
                        Text.shell("Save as planned")
                    }
                    .buttonStyle(.actionCapsule)
                    .accessibilityIdentifier("native.capture.planCard")
                }
                if card.item.issues.contains(.invoice) {
                    Button {
                        session.recordInvoice(card, today: today)
                    } label: {
                        Text.shell("Record as paid")
                    }
                    .buttonStyle(.actionCapsule)
                    .accessibilityIdentifier("native.capture.recordInvoice")
                }
            }
        }

        private var edits: some View {
            HStack {
                Button {
                    let draft = session.formDraft(for: card, today: today, locale: locale)
                    openForm(draft) { session.remove(card) }
                } label: {
                    Text.shell("Edit in form")
                }
                .buttonStyle(.actionCapsule)
                .disabled(session.unit == nil)
                .accessibilityIdentifier("native.capture.edit")
                Button(role: .destructive) {
                    session.remove(card)
                } label: {
                    Text.shell("Remove")
                }
                .buttonStyle(.actionCapsule)
            }
        }

        private var money: Money? { NativeCaptureReview.money(card, unit: session.unit) }
        private var issues: [NativeCaptureIssue] { NativeCaptureReview.issues(card, unit: session.unit) }
        private var categories: [VeyrandiCore.Category] {
            session.book.map { NativeCaptureReview.categories(for: card.item.kind, in: $0) } ?? []
        }

        private var checked: Binding<Bool> {
            .init(
                get: { session.isSelected(card.id) },
                set: { session.select(card.id, $0) })
        }

        private var categoryBinding: Binding<EntityID<VeyrandiCore.Category>?> {
            .init(
                get: { card.category?.id },
                set: { id in session.setCategory(categories.first { $0.id == id }, for: card) })
        }

        @ViewBuilder private var amount: some View {
            if hidden {
                Text.shell("Amount hidden")
            } else if let money {
                Text(verbatim: Localizer(locale: locale).money(money)).monospacedDigit()
            } else if let value = card.item.amount {
                Text(verbatim: unassigned(value)).monospacedDigit()
            } else {
                Text.shell("No amount")
            }
        }

        private func unassigned(_ value: ExactDecimal) -> String {
            if let currency = card.item.currencyCode.flatMap(Currency.init(isoCode:)) {
                let money = Money(value, currency: currency)
                if money.hasEntryPrecision { return Localizer(locale: locale).money(money) }
            }
            let number = value.decimalValue
            let least = number.exponent < 0 ? 2 : 0
            return number.formatted(.number.locale(locale).precision(.fractionLength(least...38)))
                + (card.item.currencyCode.map { "\u{00A0}" + $0 } ?? "")
        }

        private var day: String {
            let date = card.item.date ?? today
            let style = Date.FormatStyle.dateTime.day().month(.abbreviated).year().shown(in: locale)
            return NativeFinancialDay.display(date)?.formatted(style) ?? ""
        }

        private var repeatMessage: LocalizedStringKey {
            switch card.item.repeatRule {
            case .weekly: "Repeats every week. Edit it in the form to record one payment."
            case .monthly: "Repeats every month. Edit it in the form to record one payment."
            case .yearly: "Repeats every year. Edit it in the form to record one payment."
            case .unclear, nil: "The repeat is not clear. Edit it in the form to record one payment."
            }
        }

        private func message(_ issue: NativeCaptureIssue) -> LocalizedStringKey {
            switch issue {
            case .missingAmount: "No amount found. Edit it in the form."
            case .invalidAmount: "This amount cannot be saved in the account currency. Edit it in the form."
            case .severalAmounts: "Several amounts found. Check the amount before you save."
            case .otherCurrency: "The amount is in another currency than the account. Edit it in the form."
            case .repeats: repeatMessage
            case .missingDate: "No date found. Today is used."
            case .futureDate: "Dated after today. Check the date before you save."
            case .assumedDate: "No date found. The yearly payment starts on 31 December. Check the date."
            case .invoice:
                "This looks like an invoice or a bill. Save it as planned, record it as paid, or edit it in the form."
            }
        }
    }

    private extension NativeCaptureCardView {
        var sourceExcerpt: some View {
            VStack(alignment: .leading, spacing: 4) {
                Text(quote).font(Font.allo(.footnote)).fixedSize(horizontal: false, vertical: true)
                if let context, context != card.item.quote {
                    Button {
                        withAnimation(reduceMotion ? nil : Motion.settle()) { showingSource.toggle() }
                    } label: {
                        Text.shell(showingSource ? "Hide source" : "Show in source")
                            .font(Font.allo(.subheadline)).frame(minHeight: 44)
                    }
                    .buttonStyle(.borderless)
                    .accessibilityIdentifier("native.capture.sourceExcerpt")
                }
            }
            .onDisappear { showingSource = false }
        }

        var context: String? {
            let text = session.text
            guard let match = text.range(of: card.item.quote),
                text[match.upperBound...].range(of: card.item.quote) == nil
            else { return nil }
            let before = text[..<match.lowerBound].suffix(60)
            let after = text[match.upperBound...].prefix(60)
            return String(before) + card.item.quote + String(after)
        }

        var quote: AttributedString {
            var value = AttributedString(Localizer(locale: locale)("From:") + " ")
            value.foregroundColor = Lumen.secondaryInk
            let excerpt = card.item.quote
            var passage = AttributedString(showingSource ? context ?? excerpt : excerpt)
            if let match = passage.range(of: excerpt) {
                passage[match].foregroundColor = .primary
                passage[match].backgroundColor = tint.opacity(0.14)
                passage[match].inlinePresentationIntent = .stronglyEmphasized
            }
            value.append(passage)
            return value
        }

    }
#endif
