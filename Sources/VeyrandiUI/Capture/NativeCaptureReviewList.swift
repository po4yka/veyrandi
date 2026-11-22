#if os(iOS)
    import SwiftUI
    import UIKit
    import VeyrandiApplication
    import VeyrandiCore

    /// Review drafts: the summary sentence, one card per item, and Save selected. Nothing saves before Save selected.
    struct NativeCaptureReviewList: View {
        @Bindable var session: NativeCaptureSession
        let today: FinancialDate
        let openForm: (NativeEntryDraft, @escaping @MainActor () -> Void) -> Void
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.nativePalette) private var palette
        @State private var image: UIImage?

        var body: some View {
            List {
                header
                account
                // The image shows every amount, so hidden mode does not show it.
                if let image, !hidden {
                    Section {
                        Image(uiImage: image).resizable().scaledToFit().frame(maxHeight: 220)
                            .accessibilityLabel(Text.shell("Receipt image"))
                    } header: {
                        Text.shell("Source")
                    }
                }
                ForEach(session.cards) { card in
                    NativeCaptureCardView(
                        session: session, card: card, today: today, openForm: openForm,
                        tint: ShellTint.color(for: palette))
                }
                if !session.notUnderstood.isEmpty { notUnderstood }
                Section {
                    // Text sources keep an editor; an image or a file is chosen again from the input step.
                    if session.source == .text || session.source == .voice {
                        Button {
                            session.editInput()
                        } label: {
                            Text.shell("Edit the source text")
                        }
                        .disabled(session.busy || session.hasRetainedCommand)
                    }
                } footer: {
                    NativeCaptureFailureText(failure: session.failure)
                }
            }
            .task(id: session.image) { image = session.image.flatMap { UIImage(data: $0) } }
            .safeAreaInset(edge: .bottom) {
                NativeCaptureDock(
                    enabled: session.selectedReadyCount > 0 && !session.busy,
                    identifier: "native.capture.save"
                ) {
                    Task { await session.save(today: today, locale: locale) }
                } label: {
                    Text.shell("Save selected (\(session.selectedReadyCount))")
                }
            }
        }

        private var header: some View {
            Section {
                Text(summary)
                    .font(.title3)
                    .accessibilityIdentifier("native.capture.summary")
                Text.shell("Checked items are saved. An item that needs a decision starts unchecked.")
                    .font(.footnote).foregroundStyle(.secondary)
                Text.shell("Selected \(session.selected.count) of \(session.cards.count)")
                    .font(.footnote).monospacedDigit().foregroundStyle(.secondary)
                    .accessibilityIdentifier("native.capture.selected")
                if session.savedCount > 0 {
                    Group {
                        if session.savedRecordCount > 0 {
                            Text.shell("Saved \(session.savedRecordCount) records. The rest need a decision.")
                        }
                        if session.savedPlanCount > 0 {
                            Text.shell("Saved \(session.savedPlanCount) planned payments")
                        }
                    }
                    .font(.footnote).monospacedDigit()
                    .accessibilityIdentifier("native.capture.saved.partial")
                }
                NativeCaptureSaveNotes(session: session)
                if let usage = session.usage { NativeAIUsageText(usage: usage) }
            }
        }

        private var account: some View {
            Section {
                Picker(selection: Binding(get: { session.unitID }, set: { session.selectUnit($0) })) {
                    ForEach(session.units, id: \.id) { unit in
                        Text(verbatim: accountName(unit)).tag(Optional(unit.id))
                    }
                } label: {
                    Text.shell("Saves to")
                }
                .disabled(session.hasRetainedCommand)
                .accessibilityIdentifier("native.capture.account")
                if session.canKeepImage {
                    Button {
                        session.keepsImage.toggle()
                    } label: {
                        HStack {
                            Text.shell("Keep the image with the record")
                            Spacer()
                            Image(systemName: session.keepsImage ? "checkmark.circle.fill" : "circle")
                                .foregroundStyle(session.keepsImage ? Color.accentColor : Color.secondary)
                                .accessibilityHidden(true)
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .disabled(session.busy)
                    .accessibilityValue(session.keepsImage ? Text.shell("On") : Text.shell("Off"))
                    .accessibilityIdentifier("native.capture.keepImage")
                }
            } footer: {
                if session.keepsImage {
                    Text.shell("The image stays on this device as an attachment of the saved record.")
                }
            }
        }

        private var notUnderstood: some View {
            Section {
                ForEach(Array(session.notUnderstood.enumerated()), id: \.offset) { _, passage in
                    VStack(alignment: .leading, spacing: 8) {
                        Text(verbatim: hidden ? NativeCaptureVoiceInput.masked(passage) : passage)
                        HStack {
                            Button {
                                var draft = NativeEntryDraft(
                                    spaceID: session.ledger.spaceID, date: today,
                                    inputLocaleIdentifier: locale.identifier)
                                draft.source = session.unit.map {
                                    .init(spaceID: session.ledger.spaceID, id: $0.id)
                                }
                                draft.note = passage
                                openForm(draft) { session.ignore(passage) }
                            } label: {
                                Text.shell("Add manually")
                            }
                            .buttonStyle(.actionCapsule)
                            Button {
                                session.ignore(passage)
                            } label: {
                                Text.shell("Ignore")
                            }
                            .buttonStyle(.actionCapsule)
                        }
                    }
                }
            } header: {
                Text.shell("Not understood")
            }
        }

        private var summary: AttributedString {
            NativeCaptureSummaryText(
                summary: NativeCaptureReview.summary(
                    session.cards, selected: session.selected, unit: session.unit, hidden: hidden,
                    notUnderstood: session.notUnderstood.count),
                locale: locale, tint: ShellTint.color(for: palette), hidden: hidden
            ).attributed
        }

        private func accountName(_ unit: AccountUnit) -> String {
            let name = session.ledger.book?.accounts.first { $0.id == unit.account.id }?.name ?? ""
            return name + " · " + unit.currency.code
        }
    }

    /// One draft card: the check, the values, the category, the From quote, and what needs a decision.
    struct NativeCaptureCardView: View {
        @Bindable var session: NativeCaptureSession
        let card: NativeCaptureCard
        let today: FinancialDate
        let openForm: (NativeEntryDraft, @escaping @MainActor () -> Void) -> Void
        let tint: Color
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden

        var body: some View {
            Section {
                toggle
                Picker(selection: categoryBinding) {
                    Text.shell("No category").tag(Optional<EntityID<VeyrandiCore.Category>>.none)
                    ForEach(categories, id: \.id) { category in
                        Text(verbatim: category.name).tag(Optional(category.id))
                    }
                } label: {
                    Text.shell("Category")
                }
                .disabled(session.busy || session.isLocked(card))
                Text(quote)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                ForEach(issues, id: \.self) { issue in
                    Label {
                        Text.shell(message(issue))
                    } icon: {
                        Image(systemName: "exclamationmark.circle")
                    }
                    .font(.footnote)
                }
                if let duplicate = session.duplicate(of: card) { duplicateBlock(duplicate) }
                actions
            }
        }

        private var toggle: some View {
            Toggle(isOn: checked) {
                VStack(alignment: .leading, spacing: 2) {
                    if card.item.name.isEmpty {
                        Text.shell("No description").foregroundStyle(.secondary)
                    } else {
                        Text(verbatim: hidden ? NativeCaptureVoiceInput.masked(card.item.name) : card.item.name)
                    }
                    HStack(spacing: 6) {
                        amount
                        Text(verbatim: "·").foregroundStyle(.secondary).accessibilityHidden(true)
                        Text(verbatim: day).foregroundStyle(.secondary)
                        if card.item.kind == .income {
                            Text.shell("Income").foregroundStyle(.secondary)
                        }
                        if card.planned {
                            Text.shell("Planned").foregroundStyle(.secondary)
                        }
                    }
                    .font(.subheadline)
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
                    let record = NativeCaptureDuplicateText.record(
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
            .font(.footnote)
        }

        private var actions: some View {
            VStack(alignment: .leading) {
                if NativeCaptureReview.canPlan(card) || card.item.issues.contains(.invoice) { answers }
                edits
            }
            .disabled(session.busy || session.isLocked(card))
        }

        /// The Planned and Recorded answers of an invoice, and the Planned answer of a clear repeat.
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
            session.ledger.book.map { NativeCaptureReview.categories(for: card.item.kind, in: $0) } ?? []
        }

        private var checked: Binding<Bool> {
            .init(
                get: { session.selected.contains(card.id) },
                set: { value in
                    if value { session.selected.insert(card.id) } else { session.selected.remove(card.id) }
                })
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
                // The exact extracted value with its currency: this card says that the amount cannot be saved as it is.
                Text(
                    verbatim: value.decimalValue.formatted(.number.locale(locale).precision(.fractionLength(0...38)))
                        + (card.item.currencyCode.map { "\u{00A0}" + $0 } ?? "")
                ).monospacedDigit()
            } else {
                Text.shell("No amount")
            }
        }

        private var day: String {
            let date = card.item.date ?? today
            let style = Date.FormatStyle.dateTime.day().month(.abbreviated).year().locale(locale)
            return NativeFinancialDay.display(date)?.formatted(style) ?? ""
        }

        /// The source passage in the tint fill of a selected card ring, with the label color for the text.
        private var quote: AttributedString {
            var value = AttributedString(Localizer(locale: locale)("From:") + " ")
            value.foregroundColor = .secondary
            var passage = AttributedString(hidden ? NativeCaptureVoiceInput.masked(card.item.quote) : card.item.quote)
            passage.foregroundColor = .primary
            passage.backgroundColor = tint.opacity(0.14)
            value.append(passage)
            return value
        }

        /// A repeat makes a plan, so this review saves no record for it. The form records one payment on request.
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

    /// The existing record of a duplicate question. Hidden mode masks the name and leaves the amount out.
    enum NativeCaptureDuplicateText {
        static func record(
            _ name: String, _ date: FinancialDate, _ amount: Money, hidden: Bool, locale: Locale
        ) -> String {
            let style = Date.FormatStyle.dateTime.day().month(.abbreviated).year().locale(locale)
            let day = NativeFinancialDay.display(date)?.formatted(style) ?? ""
            if hidden { return [NativeCaptureVoiceInput.masked(name), day].joined(separator: " · ") }
            return [name, day, Localizer(locale: locale).money(amount)].joined(separator: " · ")
        }
    }
#endif
