import CoreSpotlight
import Foundation
import SwiftUI
import UniformTypeIdentifiers
import VeyrandiApplication
import VeyrandiCore

@MainActor
final class SystemSurfaceSearchIndex {
    static let shared = SystemSurfaceSearchIndex()
    static let domain = "dev.po4yka.veyrandi.names"

    private let index = CSSearchableIndex(name: "dev.po4yka.veyrandi.names", protectionClass: .complete)
    private var requested: [SystemSurfaceSearchName]?
    private var work: Task<Void, Never>?

    func update(_ names: [SystemSurfaceSearchName]) {
        guard requested != names else { return }
        requested = names
        let previous = work
        let index = index
        work = Task {
            await previous?.value
            do {
                try await index.deleteSearchableItems(withDomainIdentifiers: [Self.domain])
                guard !names.isEmpty else { return }
                try await index.indexSearchableItems(names.map(Self.item))
            } catch {
                if requested == names { requested = nil }
                NativeFailureLog.record("system search names", error)
            }
        }
    }

    static func link(_ identifier: String) -> URL? {
        guard let url = URL(string: identifier), SystemSurfaceLink(url: url) != nil else { return nil }
        return url
    }

    private static func item(_ name: SystemSurfaceSearchName) -> CSSearchableItem {
        let attributes = CSSearchableItemAttributeSet(contentType: .item)
        attributes.title = name.name
        attributes.contentDescription =
            switch name.kind {
            case .account: String(localized: LocalizedStringResource("Account in Veyrandi", table: "AppIntents"))
            case .goal: String(localized: LocalizedStringResource("Goal in Veyrandi", table: "AppIntents"))
            }
        let item = CSSearchableItem(
            uniqueIdentifier: name.link.url.absoluteString, domainIdentifier: domain, attributeSet: attributes)
        item.expirationDate = .distantFuture
        return item
    }
}

@MainActor
struct SystemSurfaceSearchHost: ViewModifier {
    private struct Key: Hashable {
        let basis: CalculationReadBasis?
        let enabled: Bool
        let appLocked: Bool
        let hidden: Bool
        let example: Bool
    }

    let book: FinancialEngineRead?
    let enabled: Bool
    let appLocked: Bool
    let hidden: Bool
    let example: Bool

    private var key: Key {
        Key(basis: book?.basis, enabled: enabled, appLocked: appLocked, hidden: hidden, example: example)
    }

    func body(content: Content) -> some View {
        content
            .onChange(of: key, initial: true) { index() }
            .onContinueUserActivity(CSSearchableItemActionType) { activity in
                guard enabled, !appLocked,
                    let identifier = activity.userInfo?[CSSearchableItemActivityIdentifier] as? String,
                    let url = SystemSurfaceSearchIndex.link(identifier)
                else { return }
                SystemSurfaceLinkInbox.shared.receive(url)
            }
    }

    private func index() {
        guard enabled, !appLocked, !example else {
            SystemSurfaceSearchIndex.shared.update([])
            return
        }
        SystemSurfaceSearchIndex.shared.update(
            book.map { SystemSurfaceSearchNames.names(of: $0.ledger, amountsHidden: hidden) } ?? [])
    }
}
