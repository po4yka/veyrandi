#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// Life tools: shopping lists, weekend budgets, and business records of the current book.
    struct NativeLifeToolsPage: View {
        let root: RootDestination
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.nativeLifeSession) private var life
        @State private var includeArchived = false
        @State private var creating: NativeLifeCreation?

        var body: some View {
            List {
                if let book = life?.book {
                    Section {
                        Toggle(isOn: $includeArchived) { Text.shell("Include archived") }
                            .accessibilityIdentifier("native.life.filter")
                    }
                    shoppingSection(book)
                    weekendSection(book)
                    businessSection(book)
                } else if life?.failure == .load {
                    Text.shell("Life tools could not be loaded.")
                    Button {
                        Task { await life?.load() }
                    } label: {
                        Text.shell("Retry").frame(minHeight: 44)
                    }
                    .accessibilityIdentifier("native.life.retry")
                } else {
                    ProgressView()
                }
            }
            .navigationTitle(Text.shell("Life tools"))
            .accessibilityIdentifier("native.life.tools")
            .sheet(item: $creating) { kind in
                if let life {
                    switch kind {
                    case .list: NativeShoppingListForm(session: life, existing: nil)
                    case .window: NativeWeekendWindowForm(session: life, existing: nil)
                    case .business: NativeBusinessForm(session: life, existing: nil)
                    }
                }
            }
        }

        private func visible(_ archived: Bool) -> Bool { includeArchived || !archived }

        private func shoppingSection(_ book: NativeLifeBook) -> some View {
            let lists = book.shoppingLists.filter { visible($0.archived) }
            return Section {
                createButton("New shopping list", kind: .list)
                if lists.isEmpty { empty("Add a list for your next purchase.") }
                ForEach(lists) { list in
                    row(
                        list.name, archived: list.archived,
                        route: .shoppingList(root: root, spaceID: space, listID: list.id)
                    )
                    .accessibilityIdentifier("native.life.list.row.\(list.id.uuidString)")
                }
            } header: {
                Text.shell("Shopping lists")
            }
        }

        private func weekendSection(_ book: NativeLifeBook) -> some View {
            let windows = book.weekendWindows.filter { visible($0.archived) }
            return Section {
                createButton("New weekend budget", kind: .window)
                if windows.isEmpty { empty("Add a weekend budget to follow its spending.") }
                ForEach(windows) { window in
                    row(
                        window.name, archived: window.archived,
                        route: .weekendWindow(root: root, spaceID: space, windowID: window.id)
                    )
                    .accessibilityIdentifier("native.life.window.row.\(window.id.uuidString)")
                }
            } header: {
                Text.shell("Weekend budgets")
            }
        }

        private func businessSection(_ book: NativeLifeBook) -> some View {
            let businesses = book.businesses.filter { visible($0.archived) }
            return Section {
                createButton("New business context", kind: .business)
                if businesses.isEmpty { empty("Add a business record to track income and tax.") }
                ForEach(businesses) { business in
                    row(
                        business.name, archived: business.archived,
                        route: .business(root: root, spaceID: space, businessID: business.id)
                    )
                    .accessibilityIdentifier("native.life.business.row.\(business.id.uuidString)")
                }
            } header: {
                Text.shell("Business records")
            }
        }

        private var space: UUID { ledger.spaceID.rawValue }

        private func createButton(_ title: LocalizedStringKey, kind: NativeLifeCreation) -> some View {
            Button {
                creating = kind
            } label: {
                Text.shell(title)
            }
            .buttonStyle(.actionCapsule)
            .disabled(life?.isSaving ?? true)
            .accessibilityIdentifier("native.life.new.\(kind.rawValue)")
        }

        private func empty(_ sentence: LocalizedStringKey) -> some View {
            VStack(alignment: .leading, spacing: 4) {
                Text.shell("No records yet.")
                Text.shell(sentence).font(.footnote).foregroundStyle(.secondary)
            }
            .accessibilityElement(children: .combine)
        }

        private func row(_ name: String, archived: Bool, route: ShellRoute) -> some View {
            NavigationLink(value: route) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: name)
                    if archived { Text.shell("Archived").font(.caption).foregroundStyle(.secondary) }
                }
            }
        }
    }

    /// The kind of record a Life tools create button opens.
    enum NativeLifeCreation: String, Identifiable {
        case list, window, business
        var id: String { rawValue }
    }
#endif
