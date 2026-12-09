#if os(iOS)
    public import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    public struct NativeLongevityOffer: View {
        let session: NativeLongevitySession
        let done: () -> Void
        @Environment(\.locale) private var locale
        @State private var draft: NativeLongevityDraft?
        @State private var invalid: NativeLongevityInvalid?

        public init(session: NativeLongevitySession, done: @escaping () -> Void) {
            self.session = session
            self.done = done
        }

        private var fields: Binding<NativeLongevityDraft> {
            Binding(
                get: { draft ?? NativeLongevityDraft(profile: nil, locale: locale) },
                set: { draft = $0 })
        }

        public var body: some View {
            NavigationStack {
                LumenForm {
                    Section {
                        Text.shell("life.offer")
                    }
                    if session.model.saveFailed {
                        Section {
                            Text.shell("The profile was not saved.")
                                .accessibilityIdentifier("native.longevity.saveFailed")
                        }
                    }
                    Section {
                        NativeLongevityFields(draft: fields, session: session, invalid: invalid)
                    } footer: {
                        Text.shell("life.storage")
                    }
                }
                .longevityChoiceFollowsCountry(fields, session: session)
                .accessibilityIdentifier("native.longevity.offer")
                .navigationTitle(Text.shell("Life-time estimate")).toolbarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button {
                            session.answerOffer()
                            done()
                        } label: {
                            Text.shell("Skip")
                        }
                        .accessibilityIdentifier("native.longevity.offer.skip")
                    }
                    ToolbarItem(placement: .confirmationAction) {
                        Button {
                            invalid = fields.wrappedValue.save(in: session, now: session.instant(nil))
                            if invalid == nil, !session.model.saveFailed { done() }
                        } label: {
                            Text.shell("Save")
                        }
                        .accessibilityIdentifier("native.longevity.offer.save")
                    }
                }
            }
        }
    }
#endif
