#if os(iOS)
    public import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    public struct NativeLongevityOffer: View {
        let session: NativeLongevitySession
        let done: () -> Void
        @State private var draft: NativeLongevityDraft?
        @State private var invalid: NativeLongevityInvalid?
        @State private var selecting = false
        @Environment(\.nativePalette) private var palette
        @Environment(\.locale) private var locale

        public init(session: NativeLongevitySession, done: @escaping () -> Void) {
            self.session = session
            self.done = done
        }

        private var fields: Binding<NativeLongevityDraft> {
            Binding(
                get: { draft ?? NativeLongevityDraft(profile: nil, locale: locale) },
                set: {
                    if $0 != draft { invalid = nil }
                    draft = $0
                })
        }

        private var form: some View {
            LumenForm {
                Section {
                    VStack(alignment: .leading, spacing: 4) {
                        Text.shell("Life-time estimate").font(Font.allo(.body, weight: .medium))
                            .accessibilityAddTraits(.isHeader)
                        Text.shell("life.offer")
                    }
                }
                if session.model.storage == .unavailable {
                    NativeLongevityRetry(session: session)
                } else {
                    Section {
                        NativeLongevityFields(draft: fields, selecting: $selecting, session: session, invalid: invalid)
                    } footer: {
                        Text.shell("life.storage")
                    }
                }
            }
        }

        public var body: some View {
            NavigationStack {
                form
                    .longevityCountry(fields, selecting: $selecting, session: session)
                    .onChange(of: session.model.record.offerAnswered) {
                        if session.model.record.offerAnswered { done() }
                    }
                    .accessibilityIdentifier("native.longevity.offer")
                    .navigationTitle(Text.shell("Life-time estimate")).toolbarTitleDisplayMode(.inline)
                    .toolbar(removing: .title)
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) {
                            Button {
                                done()
                            } label: {
                                Text.shell("Skip")
                            }
                            .accessibilityIdentifier("native.longevity.offer.skip")
                        }
                        ToolbarItem(placement: .confirmationAction) {
                            Button {
                                Task {
                                    invalid = await fields.wrappedValue.save(
                                        in: session, now: session.instant(nil), locale: locale)
                                }
                            } label: {
                                Text.shell("Save")
                            }
                            .disabled(session.model.storage == .unavailable)
                            .accessibilityIdentifier("native.longevity.offer.save")
                        }
                    }
            }
            .tint(ShellTint.color(for: palette))
        }
    }
#endif
