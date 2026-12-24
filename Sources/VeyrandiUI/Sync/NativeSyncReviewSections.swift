#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeSyncDevicesSection: View {
        let session: NativeSyncSession

        var body: some View {
            Section {
                ForEach(session.status.devices) { device in
                    let current = device.id == session.status.deviceID
                    LabeledContent {
                        if current {
                            Text.shell("This device")
                        } else {
                            Text(device.lastSync, format: .relative(presentation: .named))
                        }
                    } label: {
                        NativeSyncDeviceLabel(device: device)
                    }
                    .accessibilityIdentifier("native.sync.device")
                }
            } header: {
                Text.shell("Devices")
            }
        }
    }

    struct NativeSyncConflictPage: View {
        let session: NativeSyncSession
        let conflict: NativeSyncConflict
        @Environment(\.dismiss) private var dismiss
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale
        @State private var versions: NativeSyncConflictVersions?
        @State private var loaded = false

        private var rejectedIsMine: Bool { conflict.origin == .thisDevice }

        var body: some View {
            LumenList {
                versionsContent
                if let failure = session.failure, failure != .operationConflict {
                    Text.shell(NativeSyncSettings.message(failure))
                }
            }
            .navigationTitle(Text.shell("Choose a version")).toolbarTitleDisplayMode(.inline)
            .accessibilityIdentifier("native.sync.conflictPage")
            .task { await load() }
        }

        @ViewBuilder private var versionsContent: some View {
            if let versions {
                switch versions.status {
                case .different:
                    if hidden {
                        Text.shell("Amounts are hidden")
                    } else {
                        comparison(versions, rejected: true)
                        comparison(versions, rejected: false)
                        choices(versions)
                    }
                case .unsupported, .same, .applied, .incompatibleCategory:
                    if versions.status == .incompatibleCategory, !hidden {
                        comparison(versions, rejected: true)
                        if versions.records.contains(where: { $0.current != nil }) {
                            comparison(versions, rejected: false)
                        }
                    }
                    Section {
                        switch versions.status {
                        case .unsupported: Text.shell("This change cannot be compared here.")
                        case .incompatibleCategory: Text.shell("The category no longer applies to this transaction.")
                        case .applied: Text.shell("Changes saved")
                        default: Text.shell("Both devices have the same version now.")
                        }
                        Button {
                            Task { await keep(versions, rejected: false) }
                        } label: {
                            let keep = versions.status == .unsupported || versions.status == .incompatibleCategory
                            Text.shell(keep ? "Keep the current version" : "OK")
                        }
                        .disabled(session.busy)
                        .accessibilityIdentifier("native.sync.conflict.close")
                    }
                }
            } else if loaded {
                Section {
                    let stale = session.failure == .operationConflict
                    Text.shell(stale ? "This record changed after you opened it." : "The versions could not be read.")
                    Button {
                        Task { await load() }
                    } label: {
                        Text.shell(stale ? "Review again" : "Retry")
                    }
                    .buttonStyle(.actionCapsule)
                    .accessibilityIdentifier("native.sync.conflict.retry")
                }
            } else {
                LumenWaitRows()
            }
        }

        private func choices(_ review: NativeSyncConflictVersions) -> some View {
            Section {
                Button {
                    Task { await keep(review, rejected: rejectedIsMine) }
                } label: {
                    Text.shell("Keep this device's version")
                }
                .buttonStyle(.actionCapsule)
                .accessibilityIdentifier("native.sync.conflict.keepMine")
                Button {
                    Task { await keep(review, rejected: !rejectedIsMine) }
                } label: {
                    Text.shell("Keep the other device's version")
                }
                .buttonStyle(.actionCapsule)
                .accessibilityIdentifier("native.sync.conflict.keepOther")
            } footer: {
                Text.shell("Every device gets the version that you keep.")
            }
            .disabled(session.busy)
        }

        private func load() async {
            loaded = false
            versions = await session.versions(of: conflict)
            loaded = true
        }

        private func keep(_ review: NativeSyncConflictVersions, rejected: Bool) async {
            let closed = if rejected { await session.keepRejected(review) } else { await session.dismiss(review) }
            if closed { dismiss() } else { versions = nil }
        }
    }

    extension NativeSyncConflictPage {
        private func comparison(_ review: NativeSyncConflictVersions, rejected: Bool) -> some View {
            Section {
                ForEach(Array(review.accounts.enumerated()), id: \.offset) { _, pair in
                    if let value = rejected ? pair.rejected : pair.current {
                        account(value)
                    } else {
                        Text.shell("Deleted")
                    }
                }
                ForEach(Array(review.openings.enumerated()), id: \.offset) { _, pair in
                    if let value = rejected ? pair.rejected : pair.current {
                        opening(value)
                    } else {
                        Text.shell("Deleted")
                    }
                }
                related(review, rejected: rejected)
                ForEach(Array(review.records.enumerated()), id: \.offset) { _, pair in
                    if let value = rejected ? pair.rejected : pair.current {
                        record(value, review: review, rejected: rejected)
                    } else {
                        Text.shell("Deleted")
                    }
                }
            } header: {
                Text.shell(rejected == rejectedIsMine ? "This device" : "Other device")
            }
        }

        @ViewBuilder private func related(_ review: NativeSyncConflictVersions, rejected: Bool) -> some View {
            ForEach(Array(review.places.enumerated()), id: \.offset) { _, pair in
                if let place = rejected ? pair.rejected : pair.current {
                    LabeledContent {
                        Text(verbatim: place.name)
                    } label: {
                        Text.shell("Location")
                    }
                    if let address = place.address { Text(verbatim: address) }
                    if let point = place.location {
                        Text(verbatim: "\(point.latitude), \(point.longitude)").monospacedDigit()
                    }
                    lifecycle(place.metadata.state)
                }
            }
            ForEach(Array(review.payees.enumerated()), id: \.offset) { _, pair in
                if let payee = rejected ? pair.rejected : pair.current {
                    LabeledContent {
                        Text(verbatim: payee.name)
                    } label: {
                        Text.shell("Payee")
                    }
                    ForEach(payee.roles.sorted { $0.rawValue < $1.rawValue }, id: \.self) {
                        Text.shell($0.nativeRoleTitle)
                    }
                    lifecycle(payee.metadata.state)
                }
            }
        }

        @ViewBuilder private func record(
            _ event: LedgerEvent, review: NativeSyncConflictVersions, rejected: Bool
        ) -> some View {
            NativeTransactionRow(event: event)
            lifecycle(event.metadata.state)
            if event.content.annotations.excludedFromReports { Text.shell("Excluded from reports") }
            ForEach(NativeSyncConflictVersions.displayedMovements(of: event), id: \.id) { movement in
                movementRow(movement)
            }
            ForEach(event.content.conversionRates, id: \.id) { basis in
                let rate = basis.rate.canonicalString.replacingOccurrences(
                    of: ".", with: locale.decimalSeparator ?? ".")
                LabeledContent {
                    Text(verbatim: "1 \(basis.pair.source.code) = \(rate) \(basis.pair.destination.code)")
                        .monospacedDigit()
                } label: {
                    Text.shell("Rate")
                }
            }
            if let catalog = ledger.book?.catalog {
                let tags = event.content.tagLinks.compactMap { link in
                    catalog.tags.first { $0.id == link.tag.id }?.name
                }
                if !tags.isEmpty {
                    LabeledContent {
                        Text(verbatim: tags.formatted(.list(type: .and).locale(locale)))
                    } label: {
                        Text.shell("Tags")
                    }
                }
                if let place = event.content.annotations.place,
                    let name = catalog.places.first(where: { $0.id == place.id })?.name
                {
                    LabeledContent {
                        Text(verbatim: name)
                    } label: {
                        Text.shell("Location")
                    }
                }
                let assignments = review.displayedPayees(of: event, catalog: catalog, rejected: rejected)
                ForEach(assignments, id: \.component.id) { component, name in
                    LabeledContent {
                        Text(verbatim: name)
                    } label: {
                        let text = Localizer(locale: locale)
                        let role = text(String.LocalizationValue(component.purpose.nativeTitle))
                        Text(verbatim: event.components.count == 1 ? text("Payee") : text("Payee") + " · " + role)
                    }
                }
                splits(event.content.classifications, catalog: catalog)
            }
        }

        private func movementRow(_ value: AccountMovement) -> some View {
            let text = Localizer(locale: locale)
            let label = ledger.book.flatMap {
                NativeAccountUnitLabel.textIfInBook(for: value.accountUnit, in: $0, hidden: hidden, locale: locale)
            }
            return LabeledContent {
                Text(verbatim: text.money(value.amount, signed: true)).monospacedDigit()
            } label: {
                Text(verbatim: label ?? text("Unavailable"))
            }
        }

        private func splits(_ values: [ClassificationSplit], catalog: LedgerCatalog) -> some View {
            ForEach(values, id: \.id) { split in
                if values.count > 1 {
                    LabeledContent {
                        Text(verbatim: Localizer(locale: locale).money(split.amount)).monospacedDigit()
                    } label: {
                        if let name = catalog.categories.first(where: { $0.id == split.category?.id })?.name {
                            Text(verbatim: name)
                        } else {
                            Text.shell("No category")
                        }
                    }
                }
                if let note = split.note { Text(verbatim: note) }
            }
        }

        @ViewBuilder private func account(_ value: Account) -> some View {
            Text(verbatim: value.name)
            Text.shell(LocalizedStringKey(value.type.rawValue.capitalized))
            if let date = value.expiry.flatMap(NativeFinancialDay.display) {
                LabeledContent {
                    Text(date, style: .date)
                } label: {
                    Text.shell("Expiry date")
                }
            }
            LabeledContent {
                Text.shell(value.inclusion.inTotals ? "Yes" : "No")
            } label: {
                Text.shell("Include in totals")
            }
            LabeledContent {
                Text.shell(value.inclusion.liquidFunding ? "Yes" : "No")
            } label: {
                Text.shell("Set aside for plans from this account")
            }
            lifecycle(value.metadata.state)
        }

        @ViewBuilder private func opening(_ value: NativeSyncConflictVersions.Opening) -> some View {
            let localizer = Localizer(locale: locale)
            Text(verbatim: value.account)
            LabeledContent {
                Text(verbatim: localizer.money(value.opening.amount)).monospacedDigit()
            } label: {
                Text.shell("Opening balance")
            }
            if let date = NativeFinancialDay.display(value.opening.date) {
                LabeledContent {
                    Text(date, style: .date)
                } label: {
                    Text.shell("Balance date")
                }
            }
            if case .anchored(let amount) = value.balance.basis,
                let date = NativeFinancialDay.display(value.balance.cutoff)
            {
                let day = date.formatted(.dateTime.year().month().day().shown(in: locale))
                Text.shell("Balance on \(day), \(localizer.money(amount))").monospacedDigit()
            }
            lifecycle(value.opening.metadata.state)
        }

        private func lifecycle(_ state: LifecycleState) -> Text {
            switch state {
            case .active: Text.shell("Active")
            case .archived: Text.shell("Archived")
            case .trashed: Text.shell("Trash")
            }
        }

    }

    struct NativeSyncWaitingRecords: View {
        let events: Set<UUID>
        @Environment(NativeLedgerSession.self) private var ledger

        var body: some View {
            let waiting = (ledger.book?.events ?? []).filter { events.contains($0.id.rawValue) }
            if !waiting.isEmpty {
                Section {
                    ForEach(waiting, id: \.id) { NativeTransactionRow(event: $0) }
                } header: {
                    Text.shell("Waiting on this device")
                }
            }
        }
    }
#endif
