#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeCatalogEditorRoute: Identifiable {
        enum Kind { case category, tag, payee, template }
        let id = UUID()
        let kind: Kind
        let category: VeyrandiCore.Category?
        let tag: Tag?
        let counterparty: Counterparty?
        let template: EntryTemplate?
        /// The values of a new template that starts from a draft or a record.
        let prefill: EntryTemplate?
        let inputLocaleIdentifier: String
        var isCategory: Bool { kind == .category }
        var title: LocalizedStringKey {
            switch kind {
            case .category: "Category"
            case .tag: "Tag"
            case .payee: "Payee"
            case .template: "Template"
            }
        }
        var metadata: RecordMetadata? {
            category?.metadata ?? tag?.metadata ?? counterparty?.metadata ?? template?.metadata
        }
        init(category: VeyrandiCore.Category?) {
            kind = .category; self.category = category; tag = nil; counterparty = nil
            template = nil; prefill = nil; inputLocaleIdentifier = Locale.current.identifier
        }
        init(tag: Tag?) {
            kind = .tag; category = nil; self.tag = tag; counterparty = nil; template = nil; prefill = nil
            inputLocaleIdentifier = Locale.current.identifier
        }
        init(counterparty: Counterparty?) {
            kind = .payee; category = nil; tag = nil; self.counterparty = counterparty; template = nil; prefill = nil
            inputLocaleIdentifier = Locale.current.identifier
        }
        init(prefill: EntryTemplate, locale: Locale) {
            self.init(template: nil, locale: locale, prefill: prefill)
        }
        init(template: EntryTemplate?, locale: Locale, prefill: EntryTemplate? = nil) {
            kind = .template; category = nil; tag = nil; counterparty = nil; self.template = template
            self.prefill = prefill
            inputLocaleIdentifier = locale.identifier
        }
    }

    struct NativeCatalogEditorValues {
        var name: String
        var parent: ScopedReference<VeyrandiCore.Category>?
        var applicability: CategoryApplicability
        var icon: CategoryIcon
        /// `nil` until the editor reads the catalog; a new category then takes the next color of the space.
        var color: CategoryColor?
        var archived: Bool
        var roles: Set<CounterpartyRole>
        var template: NativeTemplateEditorValues
        init(route: NativeCatalogEditorRoute) {
            name = route.category?.name ?? route.tag?.name ?? route.counterparty?.name ?? route.template?.name ?? ""
            parent = route.category?.parent
            applicability = route.category?.applicability ?? .expense
            icon = route.category?.icon ?? .tag
            color = route.category?.color
            archived = route.metadata?.state == .archived
            roles = route.counterparty?.roles ?? []
            template = .init(route.template ?? route.prefill, locale: .init(identifier: route.inputLocaleIdentifier))
        }

        func command(
            route: NativeCatalogEditorRoute, source: FinancialEngineRead, deviceID: UUID,
            at instant: Date, operationID: UUID
        ) throws -> LedgerCommand {
            let metadata = try metadata(route: route, source: source, at: instant)
            let label = name.trimmingCharacters(in: .whitespacesAndNewlines)
            func catalog(_ change: NativeCatalogChange) throws -> LedgerCommand {
                try NativeCatalogPreparation.prepare(
                    change, read: source, deviceID: deviceID, at: instant, operationID: operationID)
            }
            switch route.kind {
            case .category:
                return try catalog(
                    .category(
                        .init(
                            id: route.category?.id ?? .init(route.id), metadata: metadata, name: label, parent: parent,
                            applicability: applicability, icon: icon,
                            color: color ?? source.ledger.catalog.nextCategoryColor)))
            case .tag:
                return try catalog(.tag(.init(id: route.tag?.id ?? .init(route.id), metadata: metadata, name: label)))
            case .payee:
                return try catalog(
                    .counterparty(
                        .init(
                            id: route.counterparty?.id ?? .init(route.id), metadata: metadata, name: label, roles: roles
                        )))
            case .template:
                return try NativeTemplatePreparation.prepare(
                    template.value(name: label, id: route.template?.id ?? .init(route.id), metadata: metadata),
                    read: source, deviceID: deviceID, at: instant, operationID: operationID)
            }
        }
        private func metadata(
            route: NativeCatalogEditorRoute, source: FinancialEngineRead, at instant: Date
        ) throws -> RecordMetadata {
            let old: RecordMetadata?
            switch route.kind {
            case .category: old = source.ledger.catalog.categories.first { $0.id == route.category?.id }?.metadata
            case .tag: old = source.ledger.catalog.tags.first { $0.id == route.tag?.id }?.metadata
            case .payee: old = source.ledger.catalog.counterparties.first { $0.id == route.counterparty?.id }?.metadata
            case .template: old = source.ledger.catalog.templates.first { $0.id == route.template?.id }?.metadata
            }
            return try .init(
                spaceID: source.basis.spaceID, revision: old?.revision ?? .initial,
                createdAt: old?.createdAt ?? instant, updatedAt: instant, state: archived ? .archived : .active)
        }
    }
#endif
