import AppKit
import SwiftUI
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

struct MacHistoryImportView: View {
    let ledger: MacLedger
    let close: () -> Void
    @State private var issued: NativePersonalAPIIssued?
    @State private var failed = false

    var body: some View {
        Form {
            Section {
                if let issued {
                    MacAgentConnect(issued: issued)
                    request
                } else {
                    Text(Self.intro)
                    Text("The agent sends the files you give it and the book data it reads to its model provider.")
                        .accessibilityIdentifier("historyDisclosure")
                    if failed { Text("Agent access could not be updated.") }
                    Button("Make token") {
                        Task { if await MacOwnerCheck.passes(String(localized: "make an agent token")) { issue() } }
                    }
                    .disabled(ledger.read == nil || ledger.agentRoot == nil)
                    .accessibilityIdentifier("historyMakeToken")
                }
            } header: {
                Label("Import history", systemImage: "clock.arrow.circlepath")
            }
            Button("Done", action: close).keyboardShortcut(issued == nil ? .cancelAction : .defaultAction)
        }
        .formStyle(.grouped)
    }

    private static let intro: LocalizedStringKey =
        "An agent prepares your earlier records from statements and messages. You review them before they are added."

    private var request: some View {
        let text = String(
            localized: "Import my history into Veyrandi from the folder that I name and submit it for my review.")
        return LabeledContent {
            Button("Copy") {
                NSPasteboard.general.clearContents()
                NSPasteboard.general.setString(text, forType: .string)
            }
            .accessibilityLabel(Text("Copy the request"))
            .accessibilityInputLabels([Text("Copy"), Text("Copy the request")])
        } label: {
            Text("Request for the agent")
            Text(verbatim: text).font(.footnote).textSelection(.enabled).accessibilityIdentifier("historyRequest")
        }
    }

    private func issue() {
        guard let root = ledger.agentRoot, let book = ledger.read?.ledger.spaceID.rawValue else { return }
        do {
            issued = try MacAgentFiles.grants(root: root).issue(
                name: String(localized: "History import"), scope: .readAndPropose, lifetime: .days(30), book: book,
                at: Date())
            failed = false
        } catch {
            failed = true
        }
    }
}
