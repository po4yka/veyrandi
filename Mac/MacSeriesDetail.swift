import SwiftUI
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPresentation

struct MacSeriesDetail: View {
    let ledger: MacLedger
    let read: FinancialEngineRead
    let rule: NativeRepeatingPaymentRow
    let edit: () -> Void
    let close: () -> Void
    @Environment(\.amountsHidden) private var hidden
    @State private var action: Action?
    @State private var start = Date()
    @State private var end = Date()
    @State private var bounded = false
    @State private var review: NativeOccurrencePrepared?
    @State private var issue: Text?

    private enum Action: String { case pause = "Pause schedule", resume = "Resume", end = "End schedule" }

    var body: some View {
        LabeledContent("Status") { Text(rule.macLabel) }
        if let note = rule.current.note, !hidden { Text(verbatim: note) }
        switch rule.state {
        case .ended(let date), .ending(let date):
            LabeledContent("End date") { MacFinancialDateText(day: date) }
        case .pausedSince(let date), .pausesFrom(let date):
            LabeledContent("Pause starts") { MacFinancialDateText(day: date) }
        case .paused(let until):
            LabeledContent("Pause ends") { MacFinancialDateText(day: until) }
        default: EmptyView()
        }
        if !hidden {
            if let action {
                changes(action)
            } else {
                controls.disabled(!ledger.canSave)
            }
        }
    }

    @ViewBuilder private var controls: some View {
        switch rule.state {
        case .ended: EmptyView()
        default:
            Button("Edit schedule", action: edit)
            switch rule.state {
            case .paused, .pausedSince, .pausesFrom:
                Button("Resume") { begin(.resume) }
            default:
                Button("Pause schedule") { begin(.pause) }
            }
            Button("End schedule") { begin(.end) }
        }
    }

    private func begin(_ choice: Action) {
        issue = nil
        action = choice
        start = Date()
        bounded = false
        if choice == .resume, case .pausesFrom(let date) = rule.state { start = date.macDate ?? start }
        end = start
    }

    private func changes(_ choice: Action) -> some View {
        Section {
            Group {
                DatePicker("Date", selection: $start, displayedComponents: .date)
                if choice == .pause {
                    Toggle("Set an end date", isOn: $bounded)
                    if bounded { DatePicker("End date", selection: $end, displayedComponents: .date) }
                }
                Text("Recorded payments stay in the book.")
            }.disabled(review != nil)
            if let review {
                MacPlanConfirmation(
                    ledger: ledger, read: read, command: review.command, back: { self.review = nil }, finish: close)
            } else {
                if let issue { issue }
                HStack {
                    Button("Cancel") { action = nil }
                    Button("Review changes") { prepare(choice) }.disabled(!ledger.canSave)
                }
            }
        } header: {
            Text(LocalizedStringKey(choice.rawValue))
        }
    }

    private func prepare(_ choice: Action) {
        guard let session = ledger.session, session.financialRead?.basis == read.basis else {
            issue = Text("The book changed. Reopen the editor."); return
        }
        guard let first = MacFinancialDateText.localDay(start), let last = MacFinancialDateText.localDay(end) else {
            issue = Text("Choose a valid date in Date."); return
        }
        if choice == .pause, bounded, let found = MacFormIssue.dates(start: first, end: last) {
            issue = found; return
        }
        let stamp = NativeOccurrenceStamp(operationID: UUID(), deviceID: session.deviceID, instant: Date())
        do {
            switch choice {
            case .pause:
                review = try NativeOccurrenceCommands.pause(
                    rule.id, from: first, through: bounded ? last : nil, read: read, stamp: stamp)
            case .resume:
                review = try NativeOccurrenceCommands.resume(rule.id, on: first, read: read, stamp: stamp)
            case .end:
                review = try NativeOccurrenceCommands.end(rule.id, after: first, read: read, stamp: stamp)
            }
            issue = nil
        } catch { issue = MacFormIssue.failure(error) }
    }
}

extension NativeRepeatingPaymentRow {
    var macLabel: LocalizedStringKey {
        switch state {
        case .active: "Active"
        case .pausedSince, .paused: "Paused"
        case .pausesFrom: "Pause scheduled"
        case .ending: "Ending"
        case .ended: "Ended"
        }
    }
}
