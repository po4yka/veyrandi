#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeAIReviewsPage: View {
        let session: NativeAISettingsSession
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.amountsHidden) private var hidden

        private var reviews: [NativeAIReviewPolicy] {
            session.preferences.reviews.filter { $0.spaceID == ledger.spaceID }
        }

        var body: some View {
            LumenForm {
                if !reviews.isEmpty {
                    Section {
                        ForEach(reviews) { review in
                            NavigationLink {
                                NativeAIReviewDetail(session: session, id: review.id)
                            } label: {
                                LabeledContent {
                                    LumenWords(review.paused ? "Paused" : NativeAIReviewText.cadence(review.cadence))
                                        .foregroundStyle(Lumen.secondaryInk)
                                } label: {
                                    Text(verbatim: NativeNameMask.name(review.name, hidden: hidden))
                                }
                            }
                            .accessibilityIdentifier("native.ai.review.\(review.id.uuidString)")
                        }
                    }
                }
                Section {
                    NavigationLink {
                        NativeAIReviewForm(session: session, review: nil)
                    } label: {
                        Text.shell("New periodic review")
                    }
                    .accessibilityIdentifier("native.ai.review.new")
                } footer: {
                    Text.shell(
                        """
                        A review runs only when you tap Generate. \
                        Cloud requests follow the “Review the data to send” setting.
                        """)
                }
            }
            .navigationTitle(Text.shell("Periodic reviews"))
            .toolbarTitleDisplayMode(.inline)
        }
    }

    enum NativeAIReviewText {
        static func cadence(_ cadence: NativeAIReviewCadence) -> String.LocalizationValue {
            switch cadence {
            case .weekly: "Weekly"
            case .monthly: "Monthly"
            }
        }
    }

    struct NativeAIReviewForm: View {
        let session: NativeAISettingsSession
        let review: NativeAIReviewPolicy?
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.dismiss) private var dismiss
        @Environment(\.locale) private var locale
        @State private var name = ""
        @State private var cadence = NativeAIReviewCadence.monthly
        @State private var loaded = false
        @State private var saving = false

        private var trimmed: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }

        var body: some View {
            LumenForm {
                TextField(text: $name) { Text.shell("Name").foregroundStyle(Lumen.secondaryInk) }
                    .accessibilityIdentifier("native.ai.review.name")
                Picker(selection: $cadence) {
                    ForEach(NativeAIReviewCadence.allCases, id: \.self) { value in
                        LumenWords(NativeAIReviewText.cadence(value)).tag(value)
                    }
                } label: {
                    Text.shell("Cadence")
                }
                .lumenSegmentedPicker()
                .accessibilityIdentifier("native.ai.review.cadence")
            }
            .navigationTitle(Text.shell(review == nil ? "New periodic review" : "Edit review"))
            .toolbarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(action: save) { Text.shell("Save") }
                        .disabled(saving || trimmed.isEmpty || trimmed.count > NativeAIReviewPolicy.longestName)
                        .accessibilityIdentifier("native.ai.review.save")
                }
            }
            .onAppear {
                guard !loaded else { return }
                loaded = true
                name = review?.name ?? Localizer(locale: locale)("Monthly review")
                cadence = review?.cadence ?? .monthly
            }
        }

        private func save() {
            let value =
                if let review { review.updated(name: name, cadence: cadence) } else {
                    NativeAIReviewPolicy.validated(spaceID: ledger.spaceID, name: name, cadence: cadence)
                }
            guard let value, !saving else { return }
            saving = true
            Task {
                let saved = await session.saveReview(value)
                saving = false
                if saved { dismiss() }
            }
        }
    }

    struct NativeAIReviewDetail: View {
        let session: NativeAISettingsSession
        let id: UUID
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(ShellState.self) private var shell
        @Environment(\.nativeAnalysisSession) private var analysis
        @Environment(\.settingsSheetDismiss) private var closeSettings
        @Environment(\.dismiss) private var dismiss
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @State private var askDelete = false

        private var review: NativeAIReviewPolicy? { session.preferences.reviews.first { $0.id == id } }

        private var period: NativeAIReviewPeriod? {
            guard let review, let today = NativeAnalysisConsent.day(session.now()) else { return nil }
            return review.currentPeriod(today: today, firstWeekday: Calendar.current.firstWeekday)
        }

        private var completed: NativeAnalysisRecord? {
            guard let review, let period else { return nil }
            return review.completedRun(for: period, in: analysis?.history ?? [])
        }

        var body: some View {
            LumenForm {
                if let review, let period {
                    facts(review, period: period)
                    Section {
                        generate(review, period: period)
                    } footer: {
                        if review.paused { Text.shell("Paused. Resume to generate a review.") }
                    }
                    Section {
                        NavigationLink {
                            NativeAIReviewForm(session: session, review: review)
                        } label: {
                            Text.shell("Edit review")
                        }
                        .accessibilityIdentifier("native.ai.review.edit")
                        Button {
                            Task { await session.saveReview(review.paused(!review.paused)) }
                        } label: {
                            LumenWords(review.paused ? "Resume reviews" : "Pause reviews")
                        }
                        .buttonStyle(.actionCapsule)
                        .accessibilityIdentifier("native.ai.review.pause")
                        Button(role: .destructive) {
                            askDelete = true
                        } label: {
                            Text.shell("Delete review")
                        }
                        .buttonStyle(.actionCapsule)
                        .accessibilityIdentifier("native.ai.review.delete")
                    }
                }
            }
            .navigationTitle(Text(verbatim: NativeNameMask.name(review?.name ?? "", hidden: hidden)))
            .toolbarTitleDisplayMode(.inline)
            .task {
                let language = AppLanguage(matching: locale)
                await analysis?.load(spaceID: ledger.spaceID, language: analysis?.language ?? language)
            }
            .confirmationDialog(
                Text.shell("Delete this review?"), isPresented: $askDelete, titleVisibility: .visible
            ) {
                Button(role: .destructive) {
                    Task { if await session.deleteReview(id) { dismiss() } }
                } label: {
                    Text.shell("Delete review")
                }
            } message: {
                Text.shell("Runs that it generated stay in Analysis history.")
            }
        }

        private func facts(_ review: NativeAIReviewPolicy, period: NativeAIReviewPeriod) -> some View {
            Section {
                LabeledContent {
                    LumenWords(NativeAIReviewText.cadence(review.cadence)).foregroundStyle(Lumen.secondaryInk)
                } label: {
                    Text.shell("Cadence")
                }
                LabeledContent {
                    Text(
                        verbatim: NativeFinancialDay.display(period.start)?.formatted(
                            .dateTime.day().month().shown(in: locale)) ?? ""
                    ).foregroundStyle(Lumen.secondaryInk)
                } label: {
                    Text.shell("Current period from")
                }
            }
        }

        @ViewBuilder private func generate(_ review: NativeAIReviewPolicy, period: NativeAIReviewPeriod) -> some View {
            if let completed {
                Button {
                    leaveSettings()
                    shell.open(.analytics(.historyRun(runID: completed.prepared.request.run.id.rawValue)))
                } label: {
                    Text.shell("Open current review")
                }
                .buttonStyle(.actionCapsule)
                .accessibilityIdentifier("native.ai.review.open")
            } else {
                Button {
                    leaveSettings()
                    shell.pendingAIReview = .init(
                        policy: review.id, period: period.start, monthly: review.cadence == .monthly)
                    shell.open(.analytics(.askAI))
                } label: {
                    Text.shell("Generate current review")
                }
                .buttonStyle(.actionCapsule)
                .disabled(review.paused)
                .accessibilityIdentifier("native.ai.review.generate")
            }
        }

        private func leaveSettings() {
            closeSettings?()
            shell.sheet = nil
        }
    }
#endif
