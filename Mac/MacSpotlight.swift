import CoreSpotlight
import SwiftUI
import UniformTypeIdentifiers
import VeyrandiApplication

@MainActor
final class MacSpotlightIndex {
    static let shared = MacSpotlightIndex()
    private var requested: Bool?
    private var work: Task<Void, Never>?

    func update(enabled: Bool) {
        guard MacShortcutPublisher.isAvailable, requested != enabled else { return }
        requested = enabled
        let previous = work
        work = Task {
            await previous?.value
            let index = CSSearchableIndex.default()
            do {
                if enabled {
                    let items = MacSpotlightLink.sections.map { link in
                        let attributes = CSSearchableItemAttributeSet(contentType: .item)
                        attributes.title = String(localized: link.title)
                        attributes.contentDescription = "Veyrandi"
                        return CSSearchableItem(
                            uniqueIdentifier: link.identifier, domainIdentifier: MacSpotlightLink.domain,
                            attributeSet: attributes)
                    }
                    try await index.indexSearchableItems(items)
                } else {
                    try await index.deleteSearchableItems(withDomainIdentifiers: [MacSpotlightLink.domain])
                }
            } catch {
                if requested == enabled { requested = nil }
                NativeFailureLog.record("Mac Spotlight sections", error)
            }
        }
    }
}

struct MacSpotlight: ViewModifier {
    @Binding var page: MacPage
    let available: Bool
    @AppStorage(VeyrandiMacApp.setting("macSpotlight")) private var enabled = false

    func body(content: Content) -> some View {
        content
            .onChange(of: enabled, initial: true) { _, value in
                MacSpotlightIndex.shared.update(enabled: value)
            }
            .onContinueUserActivity(CSSearchableItemActionType) { activity in
                guard enabled, available, MacShortcutPublisher.isAvailable,
                    let identifier = activity.userInfo?[CSSearchableItemActivityIdentifier] as? String,
                    let link = MacSpotlightLink(identifier: identifier)
                else { return }
                page = link.page
            }
    }
}
