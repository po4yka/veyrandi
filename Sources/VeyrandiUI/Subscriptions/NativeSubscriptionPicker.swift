#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// How a new subscription starts: a service template, or a custom one with an optional name.
    enum NativeSubscriptionStart: Hashable {
        /// The template and its name in the interface language, which becomes the editable name.
        case service(NativeSubscriptionService, name: String)
        case custom(String)
    }

    /// Add subscription: search the services, review the charges found in the records, or start a custom one.
    struct NativeSubscriptionPicker: View {
        let onChoose: (NativeSubscriptionStart) -> Void
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.dismiss) private var dismiss
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(\.locale) private var locale
        @State private var query = ""

        var body: some View {
            NavigationStack {
                List {
                    startSection
                    servicesSection
                }
                .searchable(text: $query, prompt: Text.shell("Search services"))
                .navigationTitle(Text.shell("Add subscription"))
                .toolbarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button {
                            dismiss()
                        } label: {
                            Text.shell("Cancel")
                        }
                    }
                }
            }
        }

        private var startSection: some View {
            Section {
                NavigationLink {
                    NativeSubscriptionFoundReview()
                } label: {
                    Label {
                        Text.shell("Found in your records")
                    } icon: {
                        Image(systemName: "doc.text.magnifyingglass")
                    }
                }
                .accessibilityIdentifier("native.subscription.found")
                Button {
                    choose(.custom(""))
                } label: {
                    Label {
                        Text.shell("Custom subscription")
                    } icon: {
                        Image(systemName: "square.and.pencil")
                    }
                }
                .accessibilityIdentifier("native.subscription.custom")
            }
        }

        private var servicesSection: some View {
            Section {
                ForEach(services) { service in serviceRow(service) }
                if services.isEmpty, !typed.isEmpty {
                    Button {
                        choose(.custom(typed))
                    } label: {
                        Text.shell("Add “\(typed)” as a custom subscription")
                    }
                }
            } header: {
                Text.shell("Common services")
            } footer: {
                Text.shell("A service fills the name, the type, and the repeat. You enter the price.")
            }
        }

        private var typed: String { query.trimmingCharacters(in: .whitespaces) }

        private var services: [NativeSubscriptionService] { NativeSubscriptionService.search(query) }

        private var trackedNames: Set<String> {
            Set(
                (ledger.book?.planning.subscriptions ?? []).filter { $0.subscription.metadata.state.isActive }
                    .map { $0.subscription.name.lowercased() })
        }

        private func serviceRow(_ service: NativeSubscriptionService) -> some View {
            Button {
                choose(.service(service, name: Localizer(locale: locale)(String.LocalizationValue(service.name))))
            } label: {
                LabeledContent {
                    if trackedNames.contains(service.name.lowercased()) { Text.shell("Added") }
                } label: {
                    Label {
                        VStack(alignment: .leading) {
                            Text.shell(LocalizedStringKey(service.name))
                            Text.shell(service.kind.label).font(.footnote).foregroundStyle(.secondary)
                        }
                    } icon: {
                        Image(systemName: service.symbol)
                    }
                }
            }
            .accessibilityIdentifier("native.subscription.service.\(service.id)")
        }

        private func choose(_ start: NativeSubscriptionStart) {
            onChoose(start)
            dismiss()
        }
    }
#endif
