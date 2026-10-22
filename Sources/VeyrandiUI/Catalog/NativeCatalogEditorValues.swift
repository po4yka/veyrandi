#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeCatalogEditorRoute: Identifiable {
        enum Kind { case category, tag, payee }
        let id = UUID()
        let kind: Kind
        let category: VeyrandiCore.Category?
        let tag: Tag?
        let counterparty: Counterparty?
        var isCategory: Bool { kind == .category }
        var title: LocalizedStringKey {
            switch kind {
            case .category: "Category"
            case .tag: "Tag"
            case .payee: "Payee"
            }
        }
        var metadata: RecordMetadata? { category?.metadata ?? tag?.metadata ?? counterparty?.metadata }
        init(category: VeyrandiCore.Category?) {
            kind = .category; self.category = category; tag = nil; counterparty = nil
        }
        init(tag: Tag?) { kind = .tag; category = nil; self.tag = tag; counterparty = nil }
        init(counterparty: Counterparty?) { kind = .payee; category = nil; tag = nil; self.counterparty = counterparty }
    }

    struct NativeCatalogEditorValues {
        var name: String
        var parent: ScopedReference<VeyrandiCore.Category>?
        var applicability: CategoryApplicability
        var archived: Bool
        var roles: Set<CounterpartyRole>
        init(route: NativeCatalogEditorRoute) {
            name = route.category?.name ?? route.tag?.name ?? route.counterparty?.name ?? ""
            parent = route.category?.parent
            applicability = route.category?.applicability ?? .expense
            archived = route.metadata?.state == .archived
            roles = route.counterparty?.roles ?? []
        }

        func change(
            route: NativeCatalogEditorRoute, source: FinancialEngineRead, at instant: Date
        ) throws -> NativeCatalogChange {
            let old: RecordMetadata?
            switch route.kind {
            case .category: old = source.ledger.catalog.categories.first { $0.id == route.category?.id }?.metadata
            case .tag: old = source.ledger.catalog.tags.first { $0.id == route.tag?.id }?.metadata
            case .payee: old = source.ledger.catalog.counterparties.first { $0.id == route.counterparty?.id }?.metadata
            }
            let metadata = try RecordMetadata(
                spaceID: source.basis.spaceID, revision: old?.revision ?? .initial,
                createdAt: old?.createdAt ?? instant, updatedAt: instant, state: archived ? .archived : .active)
            let label = name.trimmingCharacters(in: .whitespacesAndNewlines)
            switch route.kind {
            case .category:
                return try .category(
                    .init(
                        id: route.category?.id ?? .init(route.id), metadata: metadata, name: label, parent: parent,
                        applicability: applicability))
            case .tag:
                return try .tag(.init(id: route.tag?.id ?? .init(route.id), metadata: metadata, name: label))
            case .payee:
                return try .counterparty(
                    .init(id: route.counterparty?.id ?? .init(route.id), metadata: metadata, name: label, roles: roles))
            }
        }
    }
#endif
