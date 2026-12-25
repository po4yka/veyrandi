#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeLifeToolsPage: View {
        let root: RootDestination
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.nativeLifeSession) private var life
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(\.nativeBookWritable) private var writable
        @Environment(\.nativePalette) private var palette
        @State private var includeArchived = false
        @State private var creating: NativeLifeCreation?
        @State private var retry: NativeLifeRetry?
        @State private var memory = NativeLifeToolMemory()
        @State private var visible = false

        var body: some View {
            LumenList {
                if let book = life?.book {
                    shoppingSection(book)
                    weekendSection(book)
                    jobSection(book)
                    habitSection(book)
                    ownedSection(book)
                    if book.hasArchivedTools {
                        Section {
                            Toggle(isOn: $includeArchived) { Text.shell("Include archived") }
                                .accessibilityIdentifier("native.life.filter")
                        }
                    }
                } else if life?.failure == .load {
                    Text.shell("Life tools could not be loaded.").lumenOpenRows()
                    Button {
                        Task { await life?.load() }
                    } label: {
                        Text.shell("Retry")
                    }
                    .buttonStyle(.actionCapsule)
                    .accessibilityIdentifier("native.life.retry").lumenOpenRows()
                } else {
                    LumenWaitRows()
                }
            }
            .environment(\.nativeLifeToolsPlaying, visible && creating == nil)
            .background { NativeLifePagePresence { visible = $0 }.accessibilityHidden(true) }
            .onChange(of: life?.book, initial: true) { _, book in
                if let book { memory.open(book.toolIDs) }
            }
            .navigationTitle(Text.shell("Life tools"))
            .accessibilityIdentifier("native.life.tools")
            .sheet(item: $creating) { kind in
                if let life {
                    switch kind {
                    case .list: NativeShoppingListForm(session: life, existing: nil)
                    case .window: NativeWeekendWindowForm(session: life, existing: nil, now: ledger.now())
                    case .job: NativeJobForm(session: life, existing: nil)
                    case .habit: NativeHabitForm(session: life, existing: nil, now: ledger.now())
                    case .item:
                        NativeOwnedItemForm(
                            session: life, existing: nil, now: ledger.instant(referenceDate))
                    }
                }
            }
            .nativeLifeWriteFailure($retry, session: life)
        }

        private var space: UUID { ledger.spaceID.rawValue }
        private var today: FinancialDate? { ledger.financialDay(referenceDate) }

        private func visible(_ archived: Bool) -> Bool { includeArchived || !archived }

        private func shoppingSection(_ book: NativeLifeBook) -> some View {
            let lists = book.shoppingLists.filter { visible($0.archived) }
            return Section {
                ForEach(lists) { list in
                    NavigationLink(value: ShellRoute.shoppingList(root: root, spaceID: space, listID: list.id)) {
                        NativeShoppingToolRow(list: list, memory: memory)
                    }
                    .accessibilityIdentifier("native.life.list.row.\(list.id.uuidString)")
                }
                createRow("New shopping list", kind: .list, invitation: lists.isEmpty ? NativeSheafDrawing.blank : nil)
            } header: {
                Text.shell("Shopping lists")
            }
        }

        private func weekendSection(_ book: NativeLifeBook) -> some View {
            let windows = book.weekendWindows.filter { visible($0.archived) }
            return Section {
                ForEach(windows) { window in
                    NavigationLink(value: ShellRoute.weekendWindow(root: root, spaceID: space, windowID: window.id)) {
                        NativeWeekendToolRow(window: window, today: today, memory: memory)
                    }
                    .accessibilityIdentifier("native.life.window.row.\(window.id.uuidString)")
                }
                createRow(
                    "New weekend budget", kind: .window, invitation: windows.isEmpty ? NativeArchDrawing.blank : nil)
            } header: {
                Text.shell("Weekend budgets")
            }
        }

        private func jobSection(_ book: NativeLifeBook) -> some View {
            let jobs = book.jobs.filter { visible($0.archived) }
            return Section {
                ForEach(Array(jobs.enumerated()), id: \.element.id) { index, job in
                    NavigationLink(value: ShellRoute.job(root: root, spaceID: space, jobID: job.id.rawValue)) {
                        NativeJobToolRow(job: job, today: today, memory: memory)
                    }
                    .accessibilityIdentifier("native.life.job.row.\(job.id.rawValue.uuidString)")
                    .swipeActions(edge: .leading) { moveActions(jobs, index) }
                }
                createRow("New job", kind: .job, invitation: jobs.isEmpty ? NativeRosterDrawing.blank : nil)
            } header: {
                Text.shell("Jobs")
            }
        }

        @ViewBuilder
        private func moveActions(_ jobs: [NativeJob], _ index: Int) -> some View {
            if index > 0 {
                moveButton("Move up", jobs[index].id, jobs[index - 1].id, identifier: "native.life.job.moveUp")
            }
            if index + 1 < jobs.count {
                moveButton("Move down", jobs[index].id, jobs[index + 1].id, identifier: "native.life.job.moveDown")
            }
        }

        private func moveButton(
            _ title: LocalizedStringKey, _ job: EntityID<Job>, _ neighbor: EntityID<Job>, identifier: String
        ) -> some View {
            Button {
                Task { retry = await life?.write { try $0.swapJobs(job, neighbor) } }
            } label: {
                Text.shell(title)
            }
            .tint(ShellTint.solid(for: palette))
            .accessibilityIdentifier(identifier)
        }

        private func habitSection(_ book: NativeLifeBook) -> some View {
            let habits = book.habits.filter { visible($0.archived) }
            return Section {
                ForEach(habits) { habit in
                    NavigationLink(value: ShellRoute.habit(root: root, spaceID: space, habitID: habit.id.rawValue)) {
                        NativeHabitToolRow(habit: habit, today: today, memory: memory)
                    }
                    .accessibilityIdentifier("native.life.habit.row.\(habit.id.rawValue.uuidString)")
                }
                createRow("New habit", kind: .habit, invitation: habits.isEmpty ? NativeLoopDrawing.blank : nil)
            } header: {
                Text.shell("Habits")
            }
        }

        private func ownedSection(_ book: NativeLifeBook) -> some View {
            let items = book.ownedItems.filter { visible($0.archived) }
            return Section {
                ForEach(items) { item in
                    NavigationLink(value: ShellRoute.ownedItem(root: root, spaceID: space, itemID: item.id.rawValue)) {
                        NativeOwnedToolRow(item: item, today: today, memory: memory)
                    }
                    .accessibilityIdentifier("native.life.item.row.\(item.id.rawValue.uuidString)")
                }
                createRow("New owned item", kind: .item, invitation: items.isEmpty ? NativeRingsDrawing.blank : nil)
            } header: {
                Text.shell("Owned items")
            }
        }

        @ViewBuilder
        private func createRow(
            _ title: LocalizedStringKey, kind: NativeLifeCreation, invitation: (some NativeLifeToolDrawing)?
        ) -> some View {
            if writable {
                Button {
                    creating = kind
                } label: {
                    VStack(alignment: .leading, spacing: 12) {
                        Label {
                            Text.shell(title)
                        } icon: {
                            Image(systemName: "plus")
                        }
                        if let invitation { NativeLifeToolMark(invitation: invitation) }
                    }
                    .padding(.vertical, invitation == nil ? 0 : 4)
                    .contentShape(.rect)
                }
                .disabled(life?.isSaving ?? true)
                .accessibilityIdentifier("native.life.new.\(kind.rawValue)")
            } else if let invitation {
                VStack(alignment: .leading, spacing: 12) {
                    Text.shell("None").foregroundStyle(Lumen.secondaryInk)
                    NativeLifeToolMark(invitation: invitation)
                }
                .padding(.vertical, 4)
            }
        }
    }

    extension NativeLifeBook {
        fileprivate var hasArchivedTools: Bool {
            shoppingLists.contains(where: \.archived) || weekendWindows.contains(where: \.archived)
                || jobs.contains(where: \.archived) || habits.contains(where: \.archived)
                || ownedItems.contains(where: \.archived)
        }

        fileprivate var toolIDs: [UUID] {
            shoppingLists.map(\.id) + weekendWindows.map(\.id) + jobs.map(\.id.rawValue) + habits.map(\.id.rawValue)
                + ownedItems.map(\.id.rawValue)
        }
    }

    enum NativeLifeCreation: String, Identifiable {
        case list, window, job, habit, item
        var id: String { rawValue }
    }
#endif
