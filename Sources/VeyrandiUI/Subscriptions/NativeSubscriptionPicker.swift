#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation
    struct NativeSubscriptionPicker: View {
        let onChoose: (NativeSubscriptionStart) -> Void
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.dismiss) private var dismiss
        @Environment(\.locale) private var locale
        @State private var query = ""

        var body: some View {
            NavigationStack {
                LumenList {
                    startSection
                    servicesSection
                }
                .searchable(text: $query, prompt: Text.shell("Search services"))
                .lumenSheetTitle("Add subscription")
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

        @ViewBuilder private var servicesSection: some View {
            let brands = brands
            let owners = owners
            if !brands.isEmpty {
                Section {
                    ForEach(brands) { brand in brandRow(brand, owner: owners[brand.id]) }
                } header: {
                    if typed.isEmpty { Text.shell("Common services") }
                }
            }
            Section {
                ForEach(services) { service in serviceRow(service) }
                if !typed.isEmpty, !brands.contains(where: { $0.name.caseKey == typed.caseKey }) {
                    Button {
                        choose(.custom(typed))
                    } label: {
                        Text.shell("Add “\(typed)” as a custom subscription")
                    }
                    .buttonStyle(.actionCapsule)
                    .accessibilityIdentifier("native.subscription.typed")
                }
            } header: {
                if typed.isEmpty { Text.shell("Other") }
            } footer: {
                Text.shell("A service fills the name, the type, and the repeat. You enter the price.")
            }
        }

        private var typed: String { query.trimmingCharacters(in: .whitespaces) }

        private var services: [NativeSubscriptionService] { NativeSubscriptionService.search(query) }

        private var brands: [NativeServiceBrand] {
            typed.isEmpty ? NativeServiceCatalog.common(in: locale.region) : NativeServiceCatalog.search(typed)
        }

        private var tracked: [Subscription] {
            (ledger.book?.planning.subscriptions ?? []).map(\.subscription).filter { $0.metadata.state.isActive }
        }

        private var owners: [String: EntityID<Subscription>] {
            Dictionary(
                tracked.compactMap { owner in owner.profile.service.map { ($0, owner.id) } },
                uniquingKeysWith: { first, _ in first })
        }

        private func brandRow(_ brand: NativeServiceBrand, owner: EntityID<Subscription>?) -> some View {
            Group {
                if let owner {
                    NavigationLink {
                        NativeSubscriptionDetail(ownerID: owner)
                    } label: {
                        LabeledContent {
                            Text.shell("Added")
                        } label: {
                            NativeServiceBrandLabel(brand: brand)
                        }
                    }
                } else {
                    Button {
                        choose(.brand(brand))
                    } label: {
                        NativeServiceBrandLabel(brand: brand)
                    }
                }
            }
            .accessibilityIdentifier("native.subscription.brand.\(brand.id)")
        }

        private func serviceRow(_ service: NativeSubscriptionService) -> some View {
            Button {
                choose(.service(service, name: Localizer(locale: locale)(String.LocalizationValue(service.name))))
            } label: {
                LabeledContent {
                    if tracked.contains(where: { $0.name.caseKey == service.name.caseKey }) { Text.shell("Added") }
                } label: {
                    Label {
                        VStack(alignment: .leading) {
                            Text.shell(LocalizedStringKey(service.name))
                            Text.shell(service.kind.label).font(Font.allo(.footnote)).foregroundStyle(
                                Lumen.secondaryInk)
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
