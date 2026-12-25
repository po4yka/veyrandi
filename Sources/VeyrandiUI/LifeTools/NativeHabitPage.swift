#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeHabitPage: View {
        let habitID: EntityID<HabitRule>
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.nativeLifeSession) private var life
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @Figures private var figures
        @State private var sheet: NativeHabitSheet?
        @State private var retry: NativeLifeRetry?
        @State private var shownSlots = 14

        private var habit: NativeHabit? { life?.book?.habits.first { $0.id == habitID } }
        private var saving: Bool { life?.isSaving ?? true }
        private var today: FinancialDate? { ledger.financialDay(referenceDate) }

        var body: some View {
            LumenList {
                if let habit, let today {
                    let summary = ledger.financialRead.flatMap {
                        NativeHabitRecords.summaryIfAvailable(habit, read: $0, cutoff: today)
                    }
                    summarySection(summary)
                    slotsSection(habit, summary: summary)
                    pausesSection(habit)
                    actionsSection(habit)
                } else {
                    Text.shell("This record is no longer available.")
                }
            }
            .navigationTitle(Text(verbatim: NativeNameMask.name(habit?.name ?? "", hidden: hidden)))
            .accessibilityIdentifier("native.life.habit")
            .sheet(item: $sheet) { kind in
                if let life, let habit {
                    switch kind {
                    case .edit: NativeHabitForm(session: life, existing: habit, now: ledger.now())
                    case .pause: NativeHabitPauseForm(session: life, habit: habit, now: ledger.now())
                    case .slot(let slot): NativeHabitOutcomeForm(session: life, habit: habit, slot: slot)
                    }
                }
            }
            .nativeLifeWriteFailure($retry, session: life)
        }

        private func summarySection(_ summary: NativeHabitRecords.Summary?) -> some View {
            Section {
                count("Current streak", summary?.currentStreak, id: "native.life.habit.streak")
                count("Longest streak", summary?.longestStreak, id: "native.life.habit.longest")
                count("Avoided", summary?.avoided, id: "native.life.habit.avoided")
                count("Consumed", summary?.consumed, id: "native.life.habit.consumed")
                count("Not recorded", summary?.unknown, id: "native.life.habit.unknown")
                NativeLifeMoneyRow(
                    title: "Avoided cost", value: summary?.avoidedCost, identifier: "native.life.habit.cost",
                    estimated: true, time: avoidedTime(summary))
                if let missing = summary?.slotsWithoutEstimate, missing > 0 {
                    LumenWords("Without the usual cost, the avoided cost is unknown.")
                        .accessibilityIdentifier("native.life.habit.cost.gap")
                }
            } footer: {
                LumenWords("An estimate. No money moves and nothing is set aside for goals.")
            }
        }

        private func avoidedTime(_ summary: NativeHabitRecords.Summary?) -> (shown: String, spoken: String)? {
            guard let summary, let cost = summary.avoidedCost else { return nil }
            return figures.block({ basis in
                FigureBlock(entries: [
                    FigureEntry(
                        hours: summary.avoidedParts.flatMap { basis.flow($0).expense },
                        money: ExactRational(cost.amount), as: .cost, estimated: true)
                ])
            })?.first?.text
        }

        private func count(_ title: String.LocalizationValue, _ value: Int?, id: String) -> some View {
            LabeledContent {
                Text(verbatim: value.map { $0.formatted(.number.locale(locale)) } ?? "\u{2014}").monospacedDigit()
                    .foregroundStyle(Lumen.secondaryInk)
            } label: {
                LumenWords(title)
            }
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier(id)
        }

        private func slotsSection(_ habit: NativeHabit, summary: NativeHabitRecords.Summary?) -> some View {
            let slots = summary?.slots ?? []
            return Section {
                if slots.isEmpty { Text.shell("No occurrences up to today.") }
                ForEach(slots.prefix(shownSlots), id: \.self) { slot in
                    Button {
                        sheet = .slot(slot)
                    } label: {
                        LabeledContent {
                            LumenWords(Self.title(habit.outcome(on: slot))).foregroundStyle(Lumen.secondaryInk)
                        } label: {
                            Text(verbatim: NativePlanText.day(slot, locale: locale))
                        }
                        .frame(minHeight: 44)
                    }
                    .foregroundStyle(.primary)
                    .accessibilityIdentifier("native.life.habit.slot.\(slot)")
                }
                if slots.count > shownSlots {
                    Button {
                        shownSlots += 14
                    } label: {
                        Text.shell("Show older")
                    }
                    .buttonStyle(.actionCapsule)
                    .accessibilityIdentifier("native.life.habit.older")
                }
            } header: {
                Text.shell("Occurrences")
            }
        }

        static func title(_ outcome: NativeHabitOutcome?) -> String.LocalizationValue {
            switch outcome {
            case nil: "Not recorded"
            case .avoided: "Avoided"
            case .consumed: "Consumed"
            }
        }

        private func pausesSection(_ habit: NativeHabit) -> some View {
            Section {
                ForEach(habit.pauses, id: \.self) { pause in
                    Text(verbatim: NativeLifeFormat.range(pause, locale: locale))
                        .swipeActions {
                            Button(role: .destructive) {
                                Task {
                                    retry = await life?.write { book in
                                        guard let index = book.habits.firstIndex(where: { $0.id == habitID }) else {
                                            return
                                        }
                                        book.habits[index].pauses.removeAll { $0 == pause }
                                    }
                                }
                            } label: {
                                Text.shell("Resume")
                            }
                            .tint(ShellTint.destructive)
                        }
                        .accessibilityIdentifier("native.life.habit.pause.row")
                }
                Button {
                    sheet = .pause
                } label: {
                    Text.shell("Add pause")
                }
                .buttonStyle(.actionCapsule)
                .accessibilityIdentifier("native.life.habit.pause.add").nativeWriteControl()
            } header: {
                Text.shell("Pauses")
            }
        }

        private func actionsSection(_ habit: NativeHabit) -> some View {
            Section {
                Button {
                    sheet = .edit
                } label: {
                    Text.shell("Edit habit")
                }
                .buttonStyle(.actionCapsule)
                .accessibilityIdentifier("native.life.habit.edit").nativeWriteControl()
                Button {
                    Task {
                        retry = await life?.write { book in
                            guard let index = book.habits.firstIndex(where: { $0.id == habitID }) else { return }
                            book.habits[index].archived.toggle()
                        }
                    }
                } label: {
                    LumenWords(habit.archived ? "Restore" : "Archive")
                }
                .buttonStyle(.actionCapsule)
                .disabled(saving)
                .accessibilityIdentifier("native.life.habit.archive").nativeWriteControl()
            }
        }
    }

    enum NativeHabitSheet: Identifiable {
        case edit, pause
        case slot(FinancialDate)

        var id: String {
            switch self {
            case .edit: "edit"
            case .pause: "pause"
            case .slot(let slot): "slot.\(slot)"
            }
        }
    }
#endif
