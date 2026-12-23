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
        @Environment(\.nativeLifeTime) private var lifeTime
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.dynamicTypeSize) private var textSize
        @Figures private var figures
        @State private var includeArchived = false
        @State private var creating: NativeLifeCreation?
        @State private var retry: NativeLifeRetry?

        var body: some View {
            LumenList {
                if let book = life?.book {
                    Section {
                        Toggle(isOn: $includeArchived) { Text.shell("Include archived") }
                            .accessibilityIdentifier("native.life.filter")
                    }
                    shoppingSection(book)
                    weekendSection(book)
                    jobSection(book)
                    habitSection(book)
                    ownedSection(book)
                } else if life?.failure == .load {
                    Text.shell("Life tools could not be loaded.").lumenOpenRows()
                    Button {
                        Task { await life?.load() }
                    } label: {
                        Text.shell("Retry").frame(minHeight: 44)
                    }
                    .accessibilityIdentifier("native.life.retry").lumenOpenRows()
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

        private func visible(_ archived: Bool) -> Bool { includeArchived || !archived }

        private func shoppingSection(_ book: NativeLifeBook) -> some View {
            let lists = book.shoppingLists.filter { visible($0.archived) }
            return Section {
                createButton("New shopping list", kind: .list)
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

        private func jobSection(_ book: NativeLifeBook) -> some View {
            let jobs = book.jobs.filter { visible($0.archived) }
            return Section {
                createButton("New job", kind: .job)
                ForEach(Array(jobs.enumerated()), id: \.element.id) { index, job in
                    row(
                        job.name, archived: job.archived,
                        route: .job(root: root, spaceID: space, jobID: job.id.rawValue)
                    )
                    .accessibilityIdentifier("native.life.job.row.\(job.id.rawValue.uuidString)")
                    .swipeActions(edge: .leading) { moveActions(jobs, index) }
                }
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
            .tint(Lumen.secondaryInk)
            .accessibilityIdentifier(identifier)
        }

        private func habitSection(_ book: NativeLifeBook) -> some View {
            let habits = book.habits.filter { visible($0.archived) }
            return Section {
                createButton("New habit", kind: .habit)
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
            let times = times(items)
            let strands = ThingThread.strands(times)
            return Section {
                createButton("New owned item", kind: .item)
                ForEach(items) { item in
                    ownedRow(item, time: times[item.id], strands: strands[item.id])
                        .accessibilityIdentifier("native.life.item.row.\(item.id.rawValue.uuidString)")
                }
            } header: {
                Text.shell("Owned items")
            }
        }

        private func times(_ items: [NativeOwnedItem]) -> [EntityID<OwnedItem>: NativeOwnedItemTime] {
            guard !hidden, let lifeTime, let book = ledger.book, let today = ledger.financialDay(referenceDate) else {
                return [:]
            }
            return items.reduce(into: [:]) { times, item in
                times[item.id] = NativeOwnedItemTime.makeIfAvailable(
                    item, ledger: book, today: today, lifeTime: lifeTime)
            }
        }

        private func ownedRow(_ item: NativeOwnedItem, time: NativeOwnedItemTime?, strands: Int?) -> some View {
            NavigationLink(value: ShellRoute.ownedItem(root: root, spaceID: space, itemID: item.id.rawValue)) {
                HStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 4) {
                        LumenWords(verbatim: item.name)
                        if let time, let day = figures.workTime(ofDay: time.days, time) {
                            Text.shell("\(day.shown) a day").monospacedDigit()
                                .accessibilityLabel(Text.shell("\(day.spoken) a day"))
                                .font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
                        }
                        if item.archived {
                            Text.shell("Archived").font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
                        }
                    }
                    Spacer(minLength: 0)
                    if let strands, !textSize.isAccessibilitySize { NativeOwnedItemStrand(count: strands) }
                }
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

        private func row(_ name: String, archived: Bool, route: ShellRoute) -> some View {
            NavigationLink(value: route) {
                VStack(alignment: .leading, spacing: 2) {
                    LumenWords(verbatim: name)
                    if archived {
                        Text.shell("Archived").font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
                    }
                }
            }
        }
    }

    enum NativeLifeCreation: String, Identifiable {
        case list, window, job, habit, item
        var id: String { rawValue }
    }
#endif
