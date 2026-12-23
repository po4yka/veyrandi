import AppKit
import SwiftUI
import VeyrandiApplication
import VeyrandiPresentation

struct MacAgentConnect: View {
    let issued: NativePersonalAPIIssued

    var body: some View {
        Text("This token is shown only now.")
        Text(verbatim: issued.token).font(Font.allo(.body).monospacedDigit()).textSelection(.enabled)
            .accessibilityIdentifier("agentToken")
        if let script = Bundle.main.url(forResource: "connect-agent", withExtension: "sh") {
            Text("Paste the token when Terminal asks for it.")
            let path = script.path.replacingOccurrences(of: "'", with: "'\\''")
            MacCopyCommand(
                client: "Claude Code", text: "/bin/bash '\(path)' claude", identifier: "agentCommandClaude")
            MacCopyCommand(client: "Codex", text: "/bin/bash '\(path)' codex", identifier: "agentCommandCodex")
        }
    }
}

struct MacCopyCommand: View {
    let client: String
    let text: String
    let identifier: String

    var body: some View {
        LabeledContent {
            Button("Copy") {
                NSPasteboard.general.clearContents()
                NSPasteboard.general.setString(text, forType: .string)
                NSPasteboard.general.setString("", forType: .init("org.nspasteboard.ConcealedType"))
            }
            .accessibilityLabel(Text("Copy the command for \(client)"))
            .accessibilityInputLabels([Text("Copy"), Text("Copy the command for \(client)")])
        } label: {
            Text(verbatim: client)
            Text(verbatim: text).font(Font.allo(.footnote).monospacedDigit()).textSelection(.enabled)
                .accessibilityIdentifier(identifier)
        }
    }
}
