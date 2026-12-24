#if os(iOS)
    public import SwiftUI
    public import VeyrandiApplication
    import VeyrandiPresentation

    extension EnvironmentValues {
        @Entry public var nativeNotificationInbox: (any NativeNotificationInboxReading)?
    }

    struct NativeNotificationInboxPage: View {
        @Environment(\.nativeNotificationInbox) private var reader
        @Environment(\.openURL) private var openURL
        @Environment(ShellState.self) private var shell
        @State private var entries: [NativeInboxEntry]?

        var body: some View {
            LumenList {
                if let entries {
                    if entries.isEmpty {
                        Text.shell("No notifications").foregroundStyle(Lumen.secondaryInk)
                    }
                    ForEach(entries) { entry in
                        Button {
                            guard let link = entry.link else { return }
                            shell.sheet = nil
                            openURL(link.url)
                        } label: {
                            NativeNotificationInboxRow(entry: entry)
                        }
                        .buttonStyle(.plain)
                        .disabled(entry.link == nil)
                        .accessibilityIdentifier("native.settings.inbox.row")
                    }
                } else {
                    LumenWaitRows()
                }
            }
            .navigationTitle(Text.shell("Inbox"))
            .task { entries = await reader?.delivered() ?? [] }
        }
    }

    private struct NativeNotificationInboxRow: View {
        let entry: NativeInboxEntry
        @Environment(\.amountsHidden) private var hidden

        private var symbol: Image {
            switch entry.kind {
            case .due: Image("tab-planning", bundle: .presentation)
            case .budget: Image(systemName: "exclamationmark.circle")
            case .logging: Image(systemName: "square.and.pencil")
            case .purchase: Image(systemName: "bag")
            }
        }

        var body: some View {
            HStack(alignment: .top, spacing: 12) {
                symbol
                    .font(Font.allo(.subheadline, weight: .medium))
                    .foregroundStyle(Lumen.secondaryInk)
                    .frame(width: 32, height: 32)
                    .background(.quaternary, in: Circle())
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    HStack(alignment: .firstTextBaseline) {
                        Text(verbatim: NativeNameMask.name(entry.title, hidden: hidden))
                            .font(Font.allo(.subheadline, weight: .medium))
                        Spacer(minLength: 8)
                        Text(entry.date, format: .relative(presentation: .named)).font(Font.allo(.footnote))
                            .foregroundStyle(Lumen.secondaryInk)
                    }
                    if hidden {
                        Text.shell("Amounts are hidden").font(Font.allo(.subheadline)).foregroundStyle(
                            Lumen.secondaryInk)
                    } else {
                        Text(verbatim: entry.body).font(Font.allo(.subheadline))
                    }
                }
            }
            .contentShape(.rect)
            .accessibilityElement(children: .combine)
        }
    }
#endif
