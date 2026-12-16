#if os(iOS)
    import SwiftUI
    import UIKit
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeCaptureReviewList: View {
        @Bindable var session: NativeCaptureSession
        let today: FinancialDate
        let openForm: (NativeEntryDraft, @escaping @MainActor () -> Void) -> Void
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.nativePalette) private var palette
        @State private var image: UIImage?

        var body: some View {
            LumenList {
                account
                header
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
                if !session.unreadPages.isEmpty {
                    Section {
                        ForEach(session.unreadPages, id: \.self) { Text(verbatim: $0) }
                    }
                    .accessibilityIdentifier("native.capture.unreadPages")
                }
                Section {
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
                if !session.cards.isEmpty {
                    NativeCaptureDock(
                        enabled: session.selectedReadyCount > 0 && !session.busy,
                        identifier: "native.capture.save"
                    ) {
                        Task { await session.save(today: today, locale: locale) }
                    } label: {
                        Text.shell("Save selected (\(session.selectedReadyCount))")
                    }
                    .accessibilityValue(Text.shell("Selected \(session.selected.count) of \(session.cards.count)"))
                }
            }
        }

        private var header: some View {
            Section {
                Text(summary)
                    .font(.subheadline)
                    .accessibilityIdentifier("native.capture.summary")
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
                Picker(selection: Binding(get: { session.unit?.id }, set: { session.selectUnit($0) })) {
                    if session.unit == nil {
                        Text.shell("Choose account").tag(Optional<EntityID<AccountUnit>>.none)
                    }
                    ForEach(session.units, id: \.id) { unit in
                        Text(verbatim: accountName(unit)).tag(Optional(unit.id))
                    }
                } label: {
                    Text.shell("Saves to")
                }
                .disabled(session.busy || session.hasRetainedCommand)
                .accessibilityIdentifier("native.capture.account")
                if session.canKeepImage {
                    Button {
                        session.keepsImage.toggle()
                    } label: {
                        HStack {
                            Text.shell("Keep the image with the record")
                            Spacer()
                            Image(systemName: session.keepsImage ? "checkmark.circle.fill" : "circle")
                                .foregroundStyle(session.keepsImage ? Color.accentColor : Lumen.secondaryInk)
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
                if session.unit == nil, !session.cards.isEmpty {
                    Text.shell("Choose an account to save these drafts.")
                        .foregroundStyle(Color.primary)
                        .accessibilityIdentifier("native.capture.account.needed")
                }
                if session.keepsImage {
                    Text.shell("The image stays on this device. Each saved record gets it as an attachment.")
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
                                    spaceID: session.spaceID, date: today,
                                    inputLocaleIdentifier: locale.identifier)
                                draft.source = session.unit.map {
                                    .init(spaceID: session.spaceID, id: $0.id)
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
            .disabled(session.busy)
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
            guard let book = session.book else { return unit.currency.code }
            return NativeAccountUnitLabel.textIfInBook(
                for: .init(spaceID: book.spaceID, id: unit.id), in: book, hidden: hidden, locale: locale)
                ?? unit.currency.code
        }
    }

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
