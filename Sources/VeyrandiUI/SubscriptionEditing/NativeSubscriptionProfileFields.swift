#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeSubscriptionProfileFields: View {
        @Binding var fields: NativeSubscriptionFields
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.amountsHidden) private var hidden

        static let reminderDays = [0, 1, 2, 3, 7, 14, 30]

        var body: some View {
            Section {
                identity
                LumenPicker(selection: $fields.category) {
                    Text.shell("None").tag(EntityID<VeyrandiCore.Category>?.none)
                    ForEach(categories, id: \.id) {
                        Text(verbatim: NativeNameMask.name($0.name, hidden: hidden)).tag(Optional($0.id))
                    }
                } label: {
                    Text.shell("Category")
                }
                .accessibilityIdentifier("native.subscription.category")
                LumenPicker(selection: $fields.paymentAccount) {
                    Text.shell("None").tag(EntityID<Account>?.none)
                    ForEach(accounts, id: \.id) {
                        Text(verbatim: NativeNameMask.name($0.name, hidden: hidden)).tag(Optional($0.id))
                    }
                } label: {
                    Text.shell("Paid from")
                }
                .accessibilityIdentifier("native.subscription.account")
                LumenPicker(selection: $fields.reminder) {
                    Text.shell("Standard (1 day before)").tag(SubscriptionReminder.standard)
                    Text.shell("Off").tag(SubscriptionReminder.off)
                    ForEach(Self.reminderDays, id: \.self) { days in
                        Text.shell(days == 0 ? "On the day" : "\(days) days before")
                            .tag(SubscriptionReminder.daysBefore(days))
                    }
                } label: {
                    Text.shell("Remind me")
                }
                .accessibilityIdentifier("native.subscription.reminder")
                TextField(text: $fields.website) { Text.shell("Website").foregroundStyle(Lumen.secondaryInk) }
                    .textContentType(.URL).keyboardType(.URL).textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .accessibilityIdentifier("native.subscription.website")
            } header: {
                Text.shell("Details")
            } footer: {
                if !SubscriptionProfile.isValidWebsite(fields.website) {
                    Text.shell("Use a secure website address, such as example.com.")
                }
            }
        }

        @ViewBuilder private var identity: some View {
            NavigationLink {
                NativeServicePage(selected: fields.service) { fields.choose($0) }
            } label: {
                LabeledContent {
                    if let service = fields.service {
                        Text(
                            verbatim: NativeNameMask.name(
                                NativeServiceCatalog.brand(service)?.name ?? service, hidden: hidden))
                    } else {
                        Text.shell("None")
                    }
                } label: {
                    Text.shell("Service")
                }
            }
            .accessibilityIdentifier("native.subscription.brand")
            LumenPicker(selection: $fields.kind) {
                ForEach(SubscriptionKind.allCases, id: \.self) { Text.shell($0.label).tag($0) }
            } label: {
                Text.shell("Subscription type")
            }
            .accessibilityIdentifier("native.subscription.kind")
        }

        private var categories: [VeyrandiCore.Category] {
            (ledger.book?.catalog.categories ?? [])
                .filter { $0.metadata.state.isActive && $0.applicability != .income }
                .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
        }

        private var accounts: [Account] {
            (ledger.book?.accounts ?? []).filter { $0.metadata.state.isActive }.sorted { $0.name < $1.name }
        }
    }

    extension SubscriptionKind {
        var label: LocalizedStringKey { LocalizedStringKey(englishName) }

        func name(locale: Locale) -> String { Localizer(locale: locale)(String.LocalizationValue(englishName)) }

        private var englishName: String {
            switch self {
            case .video: "Video"
            case .music: "Music"
            case .cloudStorage: "Cloud storage"
            case .mobile: "Mobile"
            case .internet: "Internet"
            case .software: "Software"
            case .learning: "Learning"
            case .fitness: "Fitness"
            case .food: "Food"
            case .transport: "Transport"
            case .insurance: "Insurance"
            case .other: "Other"
            }
        }
    }
#endif
