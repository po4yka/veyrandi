#if os(iOS)
    import SwiftUI
    import UIKit
    import VeyrandiApplication
    import VeyrandiCore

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
                header
                account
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
                    .font(.footnote).foregroundStyle(Lumen.secondaryInk)
                Text.shell("Selected \(session.selected.count) of \(session.cards.count)")
                    .font(.footnote).monospacedDigit().foregroundStyle(Lumen.secondaryInk)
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
