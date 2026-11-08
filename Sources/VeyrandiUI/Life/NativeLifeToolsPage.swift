#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// Life tools of the current book: shopping lists, weekend budgets, business records, jobs, habits, and owned
    /// items.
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
                    jobSection(book)
                    habitSection(book)
                    ownedSection(book)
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
                    case .job: NativeJobForm(session: life, existing: nil)
                    case .habit: NativeHabitForm(session: life, existing: nil)
                    case .item: NativeOwnedItemForm(session: life, existing: nil)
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

        private func jobSection(_ book: NativeLifeBook) -> some View {
            let jobs = book.jobs.filter { visible($0.archived) }
            return Section {
                createButton("New job", kind: .job)
                if jobs.isEmpty { empty("Add a job to estimate pay from its shifts.") }
                ForEach(jobs) { job in
                    row(
                        job.name, archived: job.archived,
                        route: .job(root: root, spaceID: space, jobID: job.id.rawValue)
                    )
                    .accessibilityIdentifier("native.life.job.row.\(job.id.rawValue.uuidString)")
                }
            } header: {
                Text.shell("Jobs")
            }
        }

        private func habitSection(_ book: NativeLifeBook) -> some View {
            let habits = book.habits.filter { visible($0.archived) }
            return Section {
                createButton("New habit", kind: .habit)
                if habits.isEmpty { empty("Add a habit to follow its streak and avoided cost.") }
                ForEach(habits) { habit in
                    row(
                        habit.name, archived: habit.archived,
                        route: .habit(root: root, spaceID: space, habitID: habit.id.rawValue)
                    )
                    .accessibilityIdentifier("native.life.habit.row.\(habit.id.rawValue.uuidString)")
                }
            } header: {
                Text.shell("Habits")
            }
        }

        private func ownedSection(_ book: NativeLifeBook) -> some View {
            let items = book.ownedItems.filter { visible($0.archived) }
            return Section {
                createButton("New owned item", kind: .item)
                if items.isEmpty { empty("Add an item to keep its proof and warranty dates.") }
                ForEach(items) { item in
                    row(
                        item.name, archived: item.archived,
                        route: .ownedItem(root: root, spaceID: space, itemID: item.id.rawValue)
                    )
                    .accessibilityIdentifier("native.life.item.row.\(item.id.rawValue.uuidString)")
                }
            } header: {
                Text.shell("Owned items")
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
            .accessibilityIdentifier("native.life.new.\(kind.rawValue)").nativeWriteControl()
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
        case list, window, business, job, habit, item
        var id: String { rawValue }
    }
#endif
