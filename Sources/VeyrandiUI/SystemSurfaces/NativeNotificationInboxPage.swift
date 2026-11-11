#if os(iOS)
    public import SwiftUI
    public import VeyrandiApplication

    extension EnvironmentValues {
        /// The reader of the delivered notifications. The app sets the system reader.
        @Entry public var nativeNotificationInbox: (any NativeNotificationInboxReading)?
    }

    /// The in-app inbox of delivered notifications (DESIGN.md section 12): a glyph on a neutral circle names the kind,
    /// then the title, the time, and the body. A row opens its entity.
    struct NativeNotificationInboxPage: View {
        @Environment(\.nativeNotificationInbox) private var reader
        @Environment(\.openURL) private var openURL
        @Environment(ShellState.self) private var shell
        @State private var entries: [NativeInboxEntry]?

        var body: some View {
            List {
                if let entries {
                    if entries.isEmpty {
                        Text.shell("No notifications").foregroundStyle(.secondary)
                    }
                    ForEach(entries) { entry in
                        Button {
                            guard let link = entry.link else { return }
                            // Settings closes first, so the entity opens in its tab.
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
                    ProgressView().frame(maxWidth: .infinity)
                }
            }
            .navigationTitle(Text.shell("Inbox"))
            .task { entries = await reader?.delivered() ?? [] }
        }
    }

    private struct NativeNotificationInboxRow: View {
        let entry: NativeInboxEntry
        @Environment(\.amountsHidden) private var hidden

        private var symbol: String {
            switch entry.kind {
            case .due: "calendar.badge.clock"
            case .budget: "exclamationmark.circle"
            case .logging: "square.and.pencil"
            case .purchase: "bag"
            }
        }

        var body: some View {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: symbol)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .frame(width: 32, height: 32)
                    .background(.quaternary, in: Circle())
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    HStack(alignment: .firstTextBaseline) {
                        Text(verbatim: entry.title).font(.subheadline.weight(.semibold))
                        Spacer(minLength: 8)
                        Text(entry.date, format: .relative(presentation: .named)).font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                    // A delivered body can hold an amount, so hidden mode shows the kind and the title only.
                    if hidden {
                        Text.shell("Amounts are hidden").font(.subheadline).foregroundStyle(.secondary)
                    } else {
                        Text(verbatim: entry.body).font(.subheadline)
                    }
                }
            }
            .contentShape(.rect)
            .accessibilityElement(children: .combine)
        }
    }
#endif
