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

        private var form: some View {
            LumenForm {
                Section {
                    Text.shell("life.offer")
                }
                if session.model.storage == .unavailable {
                    NativeLongevityRetry(session: session)
                } else {
                    Section {
                        NativeLongevityFields(draft: fields, session: session, invalid: invalid)
                    } footer: {
                        Text.shell("life.storage")
                    }
                }
            }
        }

        public var body: some View {
            NavigationStack {
                form
                    .longevityChoiceFollowsCountry(fields, session: session)
                    .onChange(of: session.model.record.offerAnswered) {
                        if session.model.record.offerAnswered { done() }
                    }
                    .accessibilityIdentifier("native.longevity.offer")
                    .navigationTitle(Text.shell("Life-time estimate")).toolbarTitleDisplayMode(.inline)
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) {
                            Button {
                                Task {
                                    await session.answerOffer()
                                    if session.model.saveFailed { done() }
                                }
                            } label: {
                                Text.shell("Skip")
                            }
                            .accessibilityIdentifier("native.longevity.offer.skip")
                        }
                        ToolbarItem(placement: .confirmationAction) {
                            Button {
                                Task {
                                    invalid = await fields.wrappedValue.save(in: session, now: session.instant(nil))
                                }
                            } label: {
                                Text.shell("Save")
                            }
                            .disabled(session.model.storage == .unavailable)
                            .accessibilityIdentifier("native.longevity.offer.save")
                        }
                    }
            }
        }
    }
#endif
