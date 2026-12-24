import AppKit
import SwiftUI
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPresentation

struct MacHistoryImportView: View {
    @Environment(\.locale) private var locale
    let ledger: MacLedger
    let close: () -> Void
    @State private var issued: NativePersonalAPIIssued?
    @State private var failed = false
    @State private var grantRequest: MacAgentGrantRequest?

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
                        if let book = ledger.read?.ledger.spaceID.rawValue {
                            grantRequest = MacAgentGrantRequest(
                                book: book,
                                name: String(localized: LocalizedStringResource("History import", locale: locale)),
                                scope: .readAndPropose, days: 30, replacingUnreadable: false)
                        }
                    }
                    .disabled(ledger.read == nil || ledger.agentRoot == nil || grantRequest != nil)
                    .accessibilityIdentifier("historyMakeToken")
                }
            } header: {
                Label("Import history", systemImage: "clock.arrow.circlepath")
            }
            Button("Done", action: close).keyboardShortcut(issued == nil ? .cancelAction : .defaultAction)
        }
        .formStyle(.grouped)
        .task(id: grantRequest) {
            if let grantRequest { await issue(grantRequest) }
        }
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
            Text(verbatim: text).font(Font.allo(.footnote)).textSelection(.enabled).accessibilityIdentifier(
                "historyRequest")
        }
    }

    private func issue(_ request: MacAgentGrantRequest) async {
        defer { grantRequest = nil }
        do {
            guard let next = try await request.confirmed(for: ledger, in: locale) else { return }
            issued = next
            failed = false
        } catch {
            if !Task.isCancelled { failed = true }
        }
    }
}
