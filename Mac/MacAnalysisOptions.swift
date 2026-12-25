import SwiftUI
import VeyrandiApplication
import VeyrandiCore

struct MacAnalysisScope {
    var language: AppLanguage = .english
    var units = Set<EntityID<AccountUnit>>()
    var period: NativeSpendingRequest.Period = .month
    var domains = Set<NativeConversationDomain>()
}

struct MacAnalysisOptions: View {
    @Binding var scope: MacAnalysisScope
    let read: FinancialEngineRead
    let session: NativeAnalysisSession

    var body: some View {
        Form {
            readiness
            Section {
                Picker("Period", selection: $scope.period) {
                    Text("This month").tag(NativeSpendingRequest.Period.month)
                    Text("Last 7 days").tag(NativeSpendingRequest.Period.days(7))
                    Text("Last 30 days").tag(NativeSpendingRequest.Period.days(30))
                    Text("Last 90 days").tag(NativeSpendingRequest.Period.days(90))
                }
                let names = MacJournalNames(read.ledger)
                let units = NativeAnalysisAccountDisclosure.eligibleUnits(in: read, includingArchived: false)
                ForEach(units, id: \.id) { unit in
                    Toggle(isOn: member(unit.id, in: $scope.units)) {
                        Text(
                            verbatim: [names.accounts[unit.id], unit.currency.code].compactMap { $0 }.joined(
                                separator: " · "))
                    }
                }
                if scope.units.isEmpty { Text("Select an account.").foregroundStyle(.secondary) }
            } header: {
                Text("Accounts")
            }
            Section {
                Toggle("Budgets", isOn: member(.budgets, in: $scope.domains))
                Toggle("Subscriptions", isOn: member(.subscriptions, in: $scope.domains))
                Toggle("Planned payments", isOn: member(.planned, in: $scope.domains))
            } header: {
                Text("Also include")
            }
        }
        .formStyle(.grouped)
        .toggleStyle(.checkbox).macSolidTint()
        .accessibilityIdentifier("analysisOptions")
    }

    private var readiness: some View {
        Section {
            Picker("Language", selection: $scope.language) {
                ForEach(AppLanguage.available(in: Bundle.main.localizations), id: \.self) { language in
                    Text(verbatim: language.nativeName).tag(language)
                }
            }
            .onChange(of: scope.language) {
                session.startNewThread()
                reload()
            }
            if session.isLoading {
                ProgressView().controlSize(.small)
            } else if case .unavailable(let reason) = session.readiness {
                Text(Self.message(reason))
            } else if case .available = session.readiness {
                Label("Ready", systemImage: "checkmark.circle")
            }
            Button("Check again", action: reload)
        } header: {
            Text("Apple Intelligence on this Mac")
        } footer: {
            Text(
                "On this Mac only. Excludes notes, attachments, locations and other books."
            )
        }
    }

    private func member<T: Hashable>(_ key: T, in selection: Binding<Set<T>>) -> Binding<Bool> {
        Binding(
            get: { selection.wrappedValue.contains(key) },
            set: { enabled in
                if enabled { selection.wrappedValue.insert(key) } else { selection.wrappedValue.remove(key) }
            })
    }

    private func reload() {
        Task { await session.load(spaceID: read.basis.spaceID, language: scope.language) }
    }

    static func message(_ reason: NativeAnalysisFailure) -> LocalizedStringKey {
        switch reason {
        case .ineligible: "Apple Intelligence is not available on this Mac."
        case .disabled: "Turn on Apple Intelligence in System Settings."
        case .resourcesNotReady: "The model is still downloading. Check again later."
        case .unsupportedLanguage: "The model does not support this language."
        case .unknownUnavailable, .modelUnavailable: "The model is unavailable. Check again later."
        default: requestMessage(reason)
        }
    }

    private static func requestMessage(_ reason: NativeAnalysisFailure) -> LocalizedStringKey {
        switch reason {
        case .cancelled: "Stopped"
        case .missingExchangeRate, .mixedCurrencies:
            "Add the missing exchange rates or select accounts in one currency."
        case .invalidOutput, .unverifiedAmount: "The answer could not be verified."
        case .guardrail, .refused: "The model declined this question."
        case .capacityExceeded: "Select fewer accounts or a shorter period."
        case .staleReview, .accessChanged, .routeChanged: "The book changed. Open Ask AI again."
        case .unknownOutcome: "The request was interrupted. It will not run again automatically."
        default: "The question could not be answered. Try again."
        }
    }
}
