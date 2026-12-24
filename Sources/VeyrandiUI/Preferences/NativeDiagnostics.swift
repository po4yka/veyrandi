#if os(iOS)
    public import SwiftUI
    public import VeyrandiApplication
    import VeyrandiPresentation

    extension EnvironmentValues {
        @Entry public var nativeDiagnosticReports: (any NativeDiagnosticReports)?
    }

    struct NativeDiagnosticsLink: View {
        @Environment(\.nativeDiagnosticReports) private var store
        @State private var enabled = false

        var body: some View {
            if let store {
                NavigationLink {
                    NativeDiagnosticsPage(store: store).settingsSheetClose()
                } label: {
                    LabeledContent {
                        Text.shell(enabled ? "On" : "Off").foregroundStyle(Lumen.secondaryInk)
                    } label: {
                        Text.shell("Diagnostics")
                    }
                }
                .accessibilityIdentifier("native.settings.diagnostics")
                .onAppear { enabled = store.isEnabled }
            }
        }
    }

    private struct NativeDiagnosticsPage: View {
        let store: any NativeDiagnosticReports
        @State private var enabled = false
        @State private var reports: [NativeDiagnosticReport] = []
        @State private var failed = false

        var body: some View {
            LumenForm {
                Section {
                    Toggle(isOn: Binding(get: { enabled }, set: set)) { Text.shell("Keep diagnostics") }
                        .accessibilityIdentifier("native.settings.diagnostics.toggle")
                } footer: {
                    Text.shell(
                        "Off by default. A report has no amounts, names, or notes, and you see it before it is sent.")
                }
                if enabled {
                    Section {
                        if reports.isEmpty {
                            Text.shell("No reports. A report comes after a crash or a hang.")
                                .foregroundStyle(Lumen.secondaryInk)
                        }
                        ForEach(reports) { report in
                            NavigationLink {
                                NativeDiagnosticsReport(report: report, store: store)
                            } label: {
                                Text(report.receivedAt, format: .dateTime.day().month().year().hour().minute())
                            }
                        }
                    } header: {
                        Text.shell("Reports")
                    }
                }
                if failed {
                    Text.shell("Diagnostics could not be changed.").accessibilityIdentifier("native.diagnostics.failed")
                }
            }
            .navigationTitle(Text.shell("Diagnostics")).toolbarTitleDisplayMode(.inline)
            .onAppear(perform: reload)
        }

        private func set(_ value: Bool) {
            do { try store.setEnabled(value); failed = false } catch { failed = true }
            reload()
        }

        private func reload() {
            enabled = store.isEnabled
            reports = enabled ? store.reports() : []
        }
    }

    private struct NativeDiagnosticsReport: View {
        let report: NativeDiagnosticReport
        let store: any NativeDiagnosticReports
        @State private var contents: String?
        @State private var failed = false

        var body: some View {
            ScrollView {
                if let contents {
                    Text(verbatim: contents)
                        .font(Font.allo(.footnote).monospacedDigit()).textSelection(.enabled)
                        .frame(maxWidth: .infinity, alignment: .leading).padding()
                } else if failed {
                    Text.shell("The file could not be read.")
                } else {
                    ProgressView().lumenHold().frame(maxWidth: .infinity).padding()
                }
            }
            .task(id: report.id) {
                do { contents = try await store.contents(of: report) } catch { failed = true }
            }
            .lumenPage()
            .navigationTitle(Text(report.receivedAt, format: .dateTime.day().month().hour().minute()))
            .toolbarTitleDisplayMode(.inline)
            .toolbar {
                if contents != nil {
                    ToolbarItem(placement: .primaryAction) {
                        ShareLink(item: report.url) {
                            Label {
                                Text.shell("Send")
                            } icon: {
                                Image(systemName: "square.and.arrow.up")
                            }
                        }
                    }
                }
            }
        }
    }
#endif
