#if os(iOS)
    import SwiftUI
    import UIKit

    struct NativeRecoveryCodeView: View {
        let code: String
        let identifier: String
        let now: @Sendable () -> Date
        @ScaledMetric(relativeTo: .body) private var groupWidth = 56.0
        @State private var copied = false

        static let lifetime: TimeInterval = 120

        static func groups(_ code: String) -> [String] {
            stride(from: 0, to: code.count, by: 4).map { String(code.dropFirst($0).prefix(4)) }
        }

        static func copy(_ code: String, to pasteboard: UIPasteboard = .general, now: Date) {
            pasteboard.setItems(
                [[UIPasteboard.typeAutomatic: code]],
                options: [.localOnly: true, .expirationDate: now.addingTimeInterval(lifetime)])
        }

        var body: some View {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: groupWidth), alignment: .leading)], alignment: .leading) {
                ForEach(Array(Self.groups(code).enumerated()), id: \.offset) { _, group in
                    Text(verbatim: group).font(Font.allo(.body).monospacedDigit()).lineLimit(1).fixedSize()
                }
            }
            .environment(\.layoutDirection, .leftToRight)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(verbatim: code).speechSpellsOutCharacters())
            .accessibilityIdentifier(identifier)
            Button {
                Self.copy(code, now: now())
                copied = true
            } label: {
                Label {
                    Text.shell(copied ? "Code copied" : "Copy code")
                } icon: {
                    Image(systemName: copied ? "checkmark" : "doc.on.doc")
                }
            }
            .buttonStyle(.actionCapsule)
            .accessibilityIdentifier(identifier + ".copy")
            .task(id: copied) {
                guard copied, (try? await Task.sleep(for: .seconds(Self.lifetime))) != nil else { return }
                copied = false
            }
            Text.shell("The copy stays on this device for 2 minutes.")
                .font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
        }
    }
#endif
