#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeSubscriptionDetailsSection: View {
        let plan: SubscriptionPlan
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.openURL) private var openURL
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @State private var confirmWebsite = false
        @State private var answering = false
        @State private var answerFailed = false

        private var profile: SubscriptionProfile { plan.subscription.profile }

        var body: some View {
            Section {
                if profile.kind != .other {
                    LabeledContent {
                        Text.shell(profile.kind.label).foregroundStyle(Lumen.secondaryInk)
                    } label: {
                        Text.shell("Subscription type")
                    }
                }
                if let category {
                    LabeledContent {
                        HStack(spacing: 8) {
                            NativeEntityMark(identity: .of(category), form: .disc, discSize: 24)
                            Text(verbatim: NativeNameMask.name(category.name, hidden: hidden))
                        }
                    } label: {
                        Text.shell("Category")
                    }
                    .accessibilityElement(children: .combine)
                    .accessibilityIdentifier("native.subscription.details.category")
                }
                if let name = accountName {
                    LabeledContent {
                        Text(verbatim: name)
                    } label: {
                        Text.shell("Paid from")
                    }
                }
                LabeledContent {
                    reminder
                } label: {
                    Text.shell("Remind me")
                }
                usage
                website
            } header: {
                Text.shell("Details")
            }
        }

        private var category: VeyrandiCore.Category? {
            ledger.book.flatMap { NativeEntityIdentity.subscriptionCategory(plan.subscription, in: $0) }
        }

        private var accountName: String? {
            guard let id = profile.paymentAccount?.id else { return nil }
            return ledger.book?.accounts.first { $0.id == id }.map { NativeNameMask.name($0.name, hidden: hidden) }
        }

        private var reminder: Text {
            switch profile.reminder {
            case .standard: Text.shell("Standard (1 day before)")
            case .off: Text.shell("Off")
            case .daysBefore(0): Text.shell("On the day")
            case .daysBefore(let days): Text.shell("\(days) days before")
            }
        }

        @ViewBuilder private var usage: some View {
            if let answer = profile.usage, let date = NativeFinancialDay.display(answer.day) {
                LabeledContent {
                    Text(date, format: .dateTime.day().month().year()).foregroundStyle(Lumen.secondaryInk)
                } label: {
                    Text.shell(answer.inUse ? "In use" : "Not used")
                }
            }
            if plan.isLive(on: ledger.financialDay(referenceDate) ?? answerDay) {
                HStack {
                    Text.shell("Still using this?")
                    Spacer()
                    Button {
                        answer(true)
                    } label: {
                        Text.shell("Yes")
                    }
                    .buttonStyle(.bordered)
                    Button {
                        answer(false)
                    } label: {
                        Text.shell("No")
                    }
                    .buttonStyle(.bordered)
                }
                .disabled(answering || ledger.isSaving)
                .accessibilityIdentifier("native.subscription.usage")
                if answerFailed { Text.shell("Could not save the answer. Try again.") }
            }
        }

        private var answerDay: FinancialDate { profile.usage?.day ?? plan.horizon.start }

        @ViewBuilder private var website: some View {
            if let url = profile.website {
                Button {
                    confirmWebsite = true
                } label: {
                    Label {
                        Text.shell("Open website")
                    } icon: {
                        Image(systemName: "safari")
                    }
                }
                .accessibilityIdentifier("native.subscription.website.open")
                .confirmationDialog(
                    Text.shell("Open \(NativeNameMask.name(plan.subscription.name, hidden: hidden))'s site?"),
                    isPresented: $confirmWebsite,
                    titleVisibility: .visible
                ) {
                    Button {
                        openURL(url)
                    } label: {
                        Text.shell("Open website")
                    }
                } message: {
                    Text(verbatim: url.host() ?? url.absoluteString)
                }
            }
        }

        private func answer(_ inUse: Bool) {
            guard let today = ledger.financialDay(referenceDate) else { return }
            answering = true
            Task {
                let saved = await NativeSubscriptionQuickSave.answerUsage(
                    plan, inUse: inUse, ledger: ledger, today: today, at: ledger.instant(referenceDate))
                answerFailed = !saved
                answering = false
            }
        }
    }
#endif
