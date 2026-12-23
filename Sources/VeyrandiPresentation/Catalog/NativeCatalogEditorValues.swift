public import Foundation
public import SwiftUI
import VeyrandiApplication
public import VeyrandiCore

public struct NativeCatalogEditorRoute: Identifiable {
    public enum Kind { case category, tag, payee, template }
    public let id = UUID()
    public let kind: Kind
    public let category: VeyrandiCore.Category?
    public let tag: Tag?
    public let counterparty: Counterparty?
    public let template: EntryTemplate?
    public let prefill: EntryTemplate?
    public let inputLocaleIdentifier: String
    public var forIncome = false
    public var suggestedName = ""
    public var isCategory: Bool { kind == .category }
    public var title: String.LocalizationValue {
        switch kind {
        case .category: "Category"
        case .tag: "Tag"
        case .payee: forIncome ? "Payer" : "Payee"
        case .template: "Template"
        }
    }
    public var metadata: RecordMetadata? {
        category?.metadata ?? tag?.metadata ?? counterparty?.metadata ?? template?.metadata
    }
    public init(category: VeyrandiCore.Category?, locale: Locale) {
        kind = .category; self.category = category; tag = nil; counterparty = nil
        template = nil; prefill = nil; inputLocaleIdentifier = locale.identifier
    }
    public init(tag: Tag?, locale: Locale) {
        kind = .tag; category = nil; self.tag = tag; counterparty = nil; template = nil; prefill = nil
        inputLocaleIdentifier = locale.identifier
    }
    public init(counterparty: Counterparty?, locale: Locale) {
        kind = .payee; category = nil; tag = nil; self.counterparty = counterparty; template = nil; prefill = nil
        inputLocaleIdentifier = locale.identifier
    }
    public init(prefill: EntryTemplate, locale: Locale) {
        self.init(template: nil, locale: locale, prefill: prefill)
    }
    public init(template: EntryTemplate?, locale: Locale, prefill: EntryTemplate? = nil) {
        kind = .template; category = nil; tag = nil; counterparty = nil; self.template = template
        self.prefill = prefill
        inputLocaleIdentifier = locale.identifier
    }
}

public struct NativeCatalogEditorValues: Equatable {
    public var name: String
    public var parent: ScopedReference<VeyrandiCore.Category>?
    public var applicability: CategoryApplicability
    public var icon: CategoryIcon
    public var color: CategoryColor?
    public var archived: Bool
    public var roles: Set<CounterpartyRole>
    public var template: NativeTemplateEditorValues
    public init(route: NativeCatalogEditorRoute) {
        name =
            route.category?.name ?? route.tag?.name ?? route.counterparty?.name ?? route.template?.name
            ?? route.suggestedName
        parent = route.category?.parent
        applicability = route.category?.applicability ?? (route.forIncome ? .income : .expense)
        icon = route.category?.icon ?? .tag
        color = route.category?.color
        archived = route.metadata?.state == .archived
        roles = route.counterparty?.roles ?? []
        template = .init(route.template ?? route.prefill, locale: .init(identifier: route.inputLocaleIdentifier))
    }

    public func command(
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
