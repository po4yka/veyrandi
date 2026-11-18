#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// Settings > AI analysis > Periodic reviews: the saved reviews of the open space. A review runs only when the
    /// person taps Generate, through the normal Ask AI request.
    struct NativeAIReviewsPage: View {
        let session: NativeAISettingsSession
        @Environment(NativeLedgerSession.self) private var ledger

        private var reviews: [NativeAIReviewPolicy] {
            session.preferences.reviews.filter { $0.spaceID == ledger.spaceID }
        }

        var body: some View {
            Form {
                if !reviews.isEmpty {
                    Section {
                        ForEach(reviews) { review in
                            NavigationLink {
                                NativeAIReviewDetail(session: session, id: review.id)
                            } label: {
                                LabeledContent {
                                    Text.shell(review.paused ? "Paused" : NativeAIReviewText.cadence(review.cadence))
                                } label: {
                                    Text(verbatim: review.name)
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
                    Text.shell("A review runs only when you tap Generate. A cloud route shows the data to send first.")
                }
            }
            .navigationTitle(Text.shell("Periodic reviews"))
            .toolbarTitleDisplayMode(.inline)
        }
    }

    enum NativeAIReviewText {
        static func cadence(_ cadence: NativeAIReviewCadence) -> LocalizedStringKey {
            switch cadence {
            case .weekly: "Weekly"
            case .monthly: "Monthly"
            }
        }
    }

    /// A new review, or the name and cadence of a stored one.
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
            Form {
                TextField(text: $name) { Text.shell("Name") }
                    .accessibilityIdentifier("native.ai.review.name")
                Picker(selection: $cadence) {
                    ForEach(NativeAIReviewCadence.allCases, id: \.self) { value in
                        Text.shell(NativeAIReviewText.cadence(value)).tag(value)
                    }
                } label: {
                    Text.shell("Cadence")
                }
                .pickerStyle(.segmented)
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
                if let review { try? review.with(name: name, cadence: cadence) } else {
                    try? NativeAIReviewPolicy(spaceID: ledger.spaceID, name: name, cadence: cadence)
                }
            // A new review gets its identity here, so a second tap during the save would add a second review.
            guard let value, !saving else { return }
            saving = true
            Task {
                let saved = await session.saveReview(value)
                saving = false
                if saved { dismiss() }
            }
        }
    }

    /// One review: Generate for the current period, or open the run that this period already has.
    struct NativeAIReviewDetail: View {
        let session: NativeAISettingsSession
        let id: UUID
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(ShellState.self) private var shell
        @Environment(\.nativeAnalysisSession) private var analysis
        @Environment(\.settingsSheetDismiss) private var closeSettings
        @Environment(\.dismiss) private var dismiss
        @Environment(\.locale) private var locale
        @State private var askDelete = false

        private var review: NativeAIReviewPolicy? { session.preferences.reviews.first { $0.id == id } }

        private var period: NativeAIReviewPeriod? {
            guard let review, let today = NativeAnalysisConsent.day(Date()) else { return nil }
            return try? review.period(today: today, firstWeekday: Calendar.current.firstWeekday)
        }

        private var completed: NativeAnalysisRecord? {
            guard let review, let period else { return nil }
            return review.completedRun(for: period, in: analysis?.history ?? [])
        }

        var body: some View {
            Form {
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
                            Task { await session.saveReview((try? review.with(paused: !review.paused)) ?? review) }
                        } label: {
                            Text.shell(review.paused ? "Resume reviews" : "Pause reviews")
                        }
                        .accessibilityIdentifier("native.ai.review.pause")
                        Button(role: .destructive) {
                            askDelete = true
                        } label: {
                            Text.shell("Delete review")
                        }
                        .accessibilityIdentifier("native.ai.review.delete")
                    }
                }
            }
            .navigationTitle(Text(verbatim: review?.name ?? ""))
            .toolbarTitleDisplayMode(.inline)
            .task {
                let language: NativeAnalysisLanguage = locale.language.languageCode == .russian ? .russian : .english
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
                    Text.shell(NativeAIReviewText.cadence(review.cadence))
                } label: {
                    Text.shell("Cadence")
                }
                LabeledContent {
                    Text(
                        verbatim: NativeFinancialDay.display(period.start)?.formatted(
                            .dateTime.day().month().locale(locale)) ?? "")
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
