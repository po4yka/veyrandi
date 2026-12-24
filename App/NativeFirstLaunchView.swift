import Foundation
import SwiftUI
import VeyrandiApplication
import VeyrandiCore
import VeyrandiIntegrations
import VeyrandiPersistence
import VeyrandiPresentation
import VeyrandiUI

@MainActor
struct NativeFirstLaunchView: View {
    @State private var personal: NativeStoreConfiguration?
    @State private var selected: NativeStoreConfiguration?
    @State private var referenceDate: Date?
    @State private var valuationInstant: Date?
    @State private var example = false
    @State private var failed = false
    @State private var opening = false
    @State private var leavingExample = false
    @State private var exitFailed = false
    @State private var exampleNamespace: UUID?
    @State private var exampleWasReset = false
    @State private var shell = ShellState(space: .personal(locale: .current), now: Date())

    var body: some View {
        Group {
            if let selected {
                NativeAppView(
                    configuration: selected, demoAction: exampleAction,
                    resetExample: example ? { await resetExample() } : nil
                )
                .id(selected.spaceID)
                .environment(\.nativeOverviewReferenceDate, referenceDate)
                .environment(\.nativeOverviewValuationInstant, valuationInstant)
            } else if failed {
                ContentUnavailableView {
                    if example {
                        Text(
                            "The example could not be opened. Your data is kept.",
                            bundle: Bundle.veyrandiUI)
                    } else {
                        Text("Your records could not be opened.", bundle: Bundle.veyrandiUI)
                    }
                } actions: {
                    if example {
                        Button {
                            Task { await resetExample() }
                        } label: {
                            Text("Reset example", bundle: Bundle.veyrandiUI)
                        }
                        .accessibilityIdentifier("native.example.reset")
                    } else {
                        Button {
                            Task { await open() }
                        } label: {
                            Text("Retry", bundle: Bundle.veyrandiUI)
                        }
                    }
                }
            } else {
                AppShell(state: shell, ledger: nil, opensSetup: !example)
                    .environment(\.nativeOverviewReferenceDate, referenceDate)
                    .environment(\.nativeRootNotice, example ? AnyView(exampleNotice(accessory: true)) : nil)
            }
        }
        .disabled(leavingExample)
        .safeAreaInset(edge: .top, spacing: 0) {
            if example, failed, selected == nil { exampleNotice(accessory: false) }
        }
        .alert(
            Text("The change could not be saved. Try again.", bundle: Bundle.veyrandiUI),
            isPresented: $exitFailed
        ) {
            Button(action: requestStartOwn) { Text("Retry", bundle: Bundle.veyrandiUI) }
            Button(role: .cancel) {
            } label: {
                Text("Cancel", bundle: Bundle.veyrandiUI)
            }
        }
        .onAppear { Task.immediate { if selected == nil { await open() } } }
        .environment(\.nativeSelectedFiles, NativeSelectedFiles())
        .environment(\.nativeDiagnosticReports, NativeDiagnosticsStore.standard)
        .modifier(NativeLongevityLaunch(personal: personal))
    }

    private func exampleNotice(accessory: Bool) -> some View {
        NativeOverviewDemoBanner(
            action: requestStartOwn, disabled: personal == nil || opening || leavingExample, accessory: accessory)
    }

    private var exampleAction: (() async throws -> Void)? {
        guard example else { return nil }
        return { try await startOwn() }
    }

    private func open() async {
        guard !opening, !leavingExample else { return }
        opening = true; failed = false
        defer { opening = false }
        var reachedExample = false
        do {
            let base = try NativeStoreConfiguration.current()
            personal = base
            let choice = UserDefaults.standard.bool(forKey: choiceKey(base))
            let existing = [base.url, base.rootURL.appending(path: "local-registry.sqlite")]
                .contains { FileManager.default.fileExists(atPath: $0.path) }
            let test = base.isolatedNamespace != nil
            let requestExample = ProcessInfo.processInfo.arguments.contains("-native-test-demo")
            #if DEBUG
                if test, !existing, !requestExample, let book = try NativeTestBook.requested() {
                    try await NativeStoreLog.step("test book seed") { try await book.seed(base) }
                }
                if test, existing { try Self.damageRequestedLedger(at: base.url) }
            #endif
            guard !choice, !existing, !test || requestExample else { selected = base; return }
            example = true; reachedExample = true
            let demonstration = try NativeStoreConfiguration.demonstration(beside: base)
            exampleNamespace = demonstration.isolatedNamespace
            try await prepareExample(demonstration)
            #if DEBUG
                if test, !exampleWasReset,
                    ProcessInfo.processInfo.arguments.contains("-native-test-damaged-example")
                {
                    for suffix in ["", "-shm", "-wal"] {
                        do {
                            try FileManager.default.removeItem(atPath: demonstration.url.path + suffix)
                        } catch CocoaError.fileNoSuchFile {
                            continue
                        }
                    }
                }
            #endif
            selected = demonstration
        } catch {
            example = reachedExample
            NativeStoreLog.failure(reachedExample ? "example open" : "book open", error)
            failed = true
        }
    }

    private func prepareExample(_ configuration: NativeStoreConfiguration) async throws {
        let sample = try NativeOverviewSampleDataset(
            scope: .init(ownerID: configuration.localOwner.id, spaceID: configuration.spaceID),
            deviceID: configuration.deviceID,
            name: { [bundle = Bundle.veyrandiUI] in
                bundle.localizedString(forKey: $0, value: nil, table: nil)
            })
        let date = sample.referenceDate
        let parts = DateComponents(year: date.year, month: date.month, day: date.day, hour: 23, minute: 59)
        guard let day = Calendar(identifier: .gregorian).date(from: parts) else {
            throw DomainValidationError.invalidValue("example presentation date")
        }
        referenceDate = day
        valuationInstant = sample.referenceInstant
        let completionKey = seededKey(configuration.spaceID.rawValue)
        if !UserDefaults.standard.bool(forKey: completionKey) {
            try await seedInitialExample(configuration, sample: sample)
            try Task.checkCancellation()
            UserDefaults.standard.set(true, forKey: completionKey)
        }
    }

    private func seedInitialExample(
        _ configuration: NativeStoreConfiguration, sample: NativeOverviewSampleDataset
    ) async throws {
        let registry = try await configuration.registry()
        let accepted = try await NativeStoreLog.step("local-registry.sqlite read") { try await registry.read() }
        guard let initial = accepted.books.first(where: { $0.spaceID == configuration.spaceID }) else {
            NativeStoreLog.failure("store local-registry.sqlite example book", DomainValidationError.conflict)
            throw DomainValidationError.conflict
        }
        var designated = configuration
        designated.selectedBook = initial
        let services = try await designated.open()
        _ = try await NativeStoreLog.step("example seed") {
            try await sample.seed(repository: services.ledger, overviewStore: services.overview)
        }
        let preferences = try await configuration.personServices()
        let currency = try await preferences.currency.read()
        var revision = currency.revision
        if currency.reportingCurrency == nil {
            revision = try await preferences.currency.chooseReportingCurrency(.eur, expectedRevision: revision).revision
        }
        for fact in try sample.manualRates() where !currency.facts.contains(where: { $0.basis.id == fact.basis.id }) {
            revision = try await preferences.currency.retainManualRate(fact, expectedRevision: revision).revision
        }
    }

    private func requestStartOwn() {
        guard let personal, example, !opening, !leavingExample else { return }
        leavingExample = true
        Task {
            defer { leavingExample = false }
            do { try await finishStartingOwn(personal) } catch {
                NativeStoreLog.failure("example exit", error)
                exitFailed = true
            }
        }
    }

    private func startOwn() async throws {
        guard let personal, example, !opening, !leavingExample else {
            throw DomainValidationError.invalidState("example exit unavailable")
        }
        leavingExample = true
        defer { leavingExample = false }
        try await finishStartingOwn(personal)
    }

    private func finishStartingOwn(_ personal: NativeStoreConfiguration) async throws {
        if let exampleNamespace, exampleNamespace != personal.isolatedNamespace {
            try await UserNotificationsDailyLoggingCenter(isolatedTestNamespace: exampleNamespace).removeDailyLogging()
        }
        try Task.checkCancellation()
        UserDefaults.standard.set(true, forKey: choiceKey(personal))
        referenceDate = nil; valuationInstant = nil; example = false; failed = false; selected = personal
    }
}

extension NativeFirstLaunchView {
    private func resetExample() async {
        guard let personal, example, !opening, !leavingExample else { return }
        opening = true; failed = false; selected = nil
        do {
            if let exampleNamespace {
                if exampleNamespace != personal.isolatedNamespace {
                    try await UserNotificationsDailyLoggingCenter(isolatedTestNamespace: exampleNamespace)
                        .removeDailyLogging()
                }
                UserDefaults.standard.removeObject(forKey: seededKey(exampleNamespace))
            }
            try await NativeStoreConfiguration.discardDemonstration(beside: personal)
            exampleNamespace = nil; exampleWasReset = true
        } catch {
            NativeStoreLog.failure("example reset", error)
            opening = false; failed = true
            return
        }
        opening = false
        await open()
    }

    #if DEBUG
        private static func damageRequestedLedger(at url: URL) throws {
            guard ProcessInfo.processInfo.arguments.contains("-native-test-damaged-ledger") else { return }
            for path in [url.path + "-shm", url.path + "-wal"] where FileManager.default.fileExists(atPath: path) {
                try FileManager.default.removeItem(atPath: path)
            }
            try Data(repeating: 0x5A, count: 4096).write(to: url)
        }
    #endif

    private func seededKey(_ spaceID: UUID) -> String {
        "native.overview.example-seeded.\(spaceID.uuidString)"
    }

    private func choiceKey(_ configuration: NativeStoreConfiguration) -> String {
        "native.overview.start-own.\(configuration.spaceID.rawValue.uuidString)"
    }
}

@MainActor
struct NativeOverviewDemoBanner: View {
    @Environment(\.nativeOverviewReferenceDate) private var referenceDate
    @Environment(\.dynamicTypeSize) private var textSize
    @Environment(\.verticalSizeClass) private var verticalSizeClass
    @State private var detailsExpanded = false
    let action: () -> Void
    var disabled = false
    var accessory = false
    var body: some View {
        if accessory { line.padding(.horizontal, 16) } else { boxed }
    }
    private var line: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 12) {
                HStack(alignment: .firstTextBaseline, spacing: 12) { labelContent }
                Spacer(minLength: 0)
                startButton
            }
            HStack(spacing: 12) {
                name
                Spacer(minLength: 0)
                startButton
            }
            Menu {
                startButton
            } label: {
                HStack(spacing: 8) {
                    name
                    Spacer(minLength: 0)
                    Image(systemName: "chevron.up.chevron.down").font(Font.allo(.subheadline))
                }
                .frame(minHeight: 44).contentShape(.rect)
            }
            .buttonStyle(.plain)
        }
        .lineLimit(1)
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        .accessibilityShowsLargeContentViewer()
    }
    private var boxed: some View {
        Group {
            if textSize.isAccessibilitySize {
                DisclosureGroup(isExpanded: $detailsExpanded) {
                    startButton
                } label: {
                    label
                }
            } else {
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 12) {
                        label; Spacer(minLength: 0); startButton
                    }
                    VStack(alignment: .leading, spacing: 8) {
                        label; startButton
                    }
                }
            }
        }
        .padding(.horizontal, 16).padding(.vertical, 4)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.fill.quaternary, in: RoundedRectangle(cornerRadius: 16))
    }
    private var label: some View {
        Group {
            if verticalSizeClass == .compact {
                ViewThatFits(in: .horizontal) {
                    HStack(alignment: .firstTextBaseline, spacing: 12) { labelContent }
                        .fixedSize(horizontal: true, vertical: false)
                    stackedLabel
                }
            } else {
                stackedLabel
            }
        }
    }
    private var stackedLabel: some View {
        VStack(alignment: .leading, spacing: 2) { labelContent }
    }
    private var name: some View {
        Text("Example data", bundle: Bundle.veyrandiUI)
            .font(Font.allo(.subheadline, weight: .medium)).accessibilityIdentifier("native.overview.demo.label")
    }
    @ViewBuilder private var labelContent: some View {
        name
        if let referenceDate {
            Text(referenceDate, format: exampleDateFormat)
                .font(Font.allo(.footnote)).foregroundStyle(
                    Color("ShellSecondaryLabel", bundle: Bundle.presentation))
        }
    }
    private var exampleDateFormat: Date.FormatStyle {
        textSize.isAccessibilitySize ? .dateTime.day().month(.abbreviated) : .dateTime.day().month(.abbreviated).year()
    }
    private var startButton: some View {
        Button(action: action) {
            Text("Start with my data", bundle: Bundle.veyrandiUI)
                .font(Font.allo(.subheadline)).frame(minHeight: 44)
        }
        .buttonStyle(.borderless).disabled(disabled)
        .accessibilityIdentifier("native.overview.demo.startOwn")
    }
}
