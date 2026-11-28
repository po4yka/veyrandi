#if os(iOS)
    import SwiftUI
    import VeyrandiApplication

    struct NativeDiagnosticsLink: View {
        @State private var enabled = false

        var body: some View {
            if let store = NativeDiagnosticsStore.standard {
                NavigationLink {
                    NativeDiagnosticsPage(store: store)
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
        let store: NativeDiagnosticsStore
        @State private var enabled = false
        @State private var reports: [NativeDiagnosticsStore.Report] = []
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
                                NativeDiagnosticsReport(report: report)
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
        let report: NativeDiagnosticsStore.Report

        private var text: String {
            do {
                return try String(contentsOf: report.url, encoding: .utf8)
            } catch {
                NativeFailureLog.record("diagnostics report read", error)
                return ""
            }
        }

        var body: some View {
            ScrollView {
                Text(verbatim: text)
                    .font(.caption.monospaced()).textSelection(.enabled)
                    .frame(maxWidth: .infinity, alignment: .leading).padding()
            }
            .lumenPage()
            .navigationTitle(Text(report.receivedAt, format: .dateTime.day().month().hour().minute()))
            .toolbarTitleDisplayMode(.inline)
            .toolbar {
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
#endif
