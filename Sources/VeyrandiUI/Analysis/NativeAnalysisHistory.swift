#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeAnalysisHistorySection: View {
        let session: NativeAnalysisSession
        var body: some View {
            Section {
                if session.history.isEmpty { Text.shell("No analysis history yet") }
                ForEach(session.history, id: \.prepared.request.run.id) { record in
                    NavigationLink(
                        value: ShellRoute.analytics(.historyRun(runID: record.prepared.request.run.id.rawValue))
                    ) {
                        VStack(alignment: .leading, spacing: 4) {
                            if let question = record.prepared.request.conversation?.question {
                                NativeConversationQuestionText(question: question).lineLimit(2)
                            }
                            Text.shell(LocalizedStringKey(record.statusKey))
                            Text(
                                record.prepared.capturedAt,
                                format: .dateTime.year().month().day().hour().minute().second()
                            )
                            .font(.caption).foregroundStyle(Color.primary)
                            .accessibilityIdentifier(
                                "native.analysis.history.capturedAt.\(record.prepared.request.run.id.rawValue)")
                        }
                    }
                    .accessibilityIdentifier("native.analysis.history.run.\(record.prepared.request.run.id.rawValue)")
                }
            } header: {
                Text.shell("Analysis history")
            }
        }
    }

    struct NativeAnalysisHistoryDetail: View {
        let runID: EntityID<AnalysisRun>
        @Environment(\.nativeAnalysisSession) private var session
        @State private var delivery: NativeAnalysisDelivery?
        var body: some View {
            List {
                if let delivery {
                    NativeAnalysisDeliverySection(
                        delivery: delivery, headerIdentifier: "native.analysis.history.detail")
                } else {
                    ProgressView()
                }
            }
            .navigationTitle(Text.shell("Analysis history"))
            .toolbarTitleDisplayMode(.inline)
            .task { delivery = await session?.historyRecord(runID: runID) }
            .onDisappear { delivery = nil }
        }
    }
#endif
