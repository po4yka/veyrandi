import Foundation
import SwiftUI
import VeyrandiApplication
import VeyrandiCore
import VeyrandiIntegrations
import VeyrandiPersistence
import VeyrandiUI

private enum FirstLaunchChoice: String { case own, example }

@MainActor
struct NativeFirstLaunchView: View {
    @State private var welcoming = false
    @State private var personal: NativeStoreConfiguration?
    @State private var selected: NativeStoreConfiguration?
    @State private var prepare: (() async throws -> Void)?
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
            if welcoming {
                NativeWelcomeView(startOwn: { choose(.own) }, tryExample: { choose(.example) })
            } else if let selected {
                NativeAppView(
                    configuration: selected, demoAction: exampleAction,
                    resetExample: example ? { await resetExample() } : nil, prepare: example ? prepare : nil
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
                AppShell(state: shell, ledger: nil, opensSetup: !example).allowsHitTesting(false)
                    .environment(\.nativeOverviewReferenceDate, referenceDate)
                    .environment(\.nativeRootNotice, example ? AnyView(exampleNotice(inRoot: true)) : nil)
            }
        }
        .disabled(leavingExample)
        .safeAreaInset(edge: .top, spacing: 0) {
            if example, failed, selected == nil { exampleNotice(inRoot: false) }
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
        .onAppear { Task.immediate { if selected == nil, !welcoming { await open() } } }
        .environment(\.nativeSelectedFiles, NativeSelectedFiles())
        .environment(\.nativeDiagnosticReports, NativeDiagnosticsStore.standard)
        .modifier(NativeLongevityLaunch(personal: welcoming ? nil : personal))
    }

    private func exampleNotice(inRoot: Bool) -> some View {
        NativeOverviewDemoBanner(
            action: requestStartOwn, disabled: personal == nil || opening || leavingExample, inRoot: inRoot)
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
            let choice = UserDefaults.standard.string(forKey: choiceKey(base)).flatMap(FirstLaunchChoice.init)
            let existing = [base.url, base.rootURL.appending(path: "local-registry.sqlite")]
                .contains { FileManager.default.fileExists(atPath: $0.path) }
            let test = base.isolatedNamespace != nil
            let requestExample = test && ProcessInfo.processInfo.arguments.contains("-native-test-demo")
            #if DEBUG
                let offersChoice = !test || ProcessInfo.processInfo.arguments.contains("-native-test-welcome")
                if test, !existing, !requestExample, let book = try NativeTestBook.requested() {
                    try await NativeStoreLog.step("test book seed") { try await book.seed(base) }
                }
                if test, existing { try Self.damageRequestedLedger(at: base.url) }
            #else
                let offersChoice = !test
            #endif
            guard choice != .own, !existing, offersChoice || requestExample else { selected = base; return }
            guard choice == .example || requestExample else { welcoming = true; return }
            example = true; reachedExample = true
            let demonstration = try NativeStoreConfiguration.demonstration(beside: base)
            exampleNamespace = demonstration.isolatedNamespace
            let seed = try exampleSeed(demonstration, fixture: requestExample)
            prepare = {
                try await seed()
                #if DEBUG
                    if test, !exampleWasReset { try Self.damageRequestedExample(at: demonstration.url) }
                #endif
            }
            selected = demonstration
        } catch {
            example = reachedExample
            NativeStoreLog.failure(reachedExample ? "example open" : "book open", error)
            failed = true
        }
    }

    private func choose(_ choice: FirstLaunchChoice) {
        guard welcoming, let personal else { return }
        UserDefaults.standard.set(choice.rawValue, forKey: choiceKey(personal))
        welcoming = false
        guard choice == .example else { selected = personal; return }
        example = true
        Task.immediate { await open() }
    }

    private func exampleSeed(
        _ configuration: NativeStoreConfiguration, fixture: Bool
    ) throws -> () async throws -> Void {
        let sample = try NativeOverviewSampleDataset(
            scope: .init(ownerID: configuration.localOwner.id, spaceID: configuration.spaceID),
            deviceID: configuration.deviceID,
            referenceInstant: exampleInstant(configuration.spaceID.rawValue, fixture: fixture),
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
        return {
            guard !UserDefaults.standard.bool(forKey: completionKey) else { return }
            try await configuration.seedExample(sample)
            try Task.checkCancellation()
            UserDefaults.standard.set(true, forKey: completionKey)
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
        UserDefaults.standard.set(FirstLaunchChoice.own.rawValue, forKey: choiceKey(personal))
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
            if let exampleNamespace { UserDefaults.standard.removeObject(forKey: dateKey(exampleNamespace)) }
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
        private static func damageRequestedExample(at url: URL) throws {
            guard ProcessInfo.processInfo.arguments.contains("-native-test-damaged-example") else { return }
            for suffix in ["", "-shm", "-wal"] where FileManager.default.fileExists(atPath: url.path + suffix) {
                try FileManager.default.removeItem(atPath: url.path + suffix)
            }
        }

        private static func damageRequestedLedger(at url: URL) throws {
            guard ProcessInfo.processInfo.arguments.contains("-native-test-damaged-ledger") else { return }
            for path in [url.path + "-shm", url.path + "-wal"] where FileManager.default.fileExists(atPath: path) {
                try FileManager.default.removeItem(atPath: path)
            }
            try Data(repeating: 0x5A, count: 4096).write(to: url)
        }
    #endif

    private func exampleInstant(_ spaceID: UUID, fixture: Bool) throws -> Date {
        if fixture { return NativeOverviewSampleDataset.fixtureInstant }
        if let saved = UserDefaults.standard.object(forKey: dateKey(spaceID)) as? Date { return saved }
        guard let latest = NativeOverviewSampleDataset.latestReference(before: Date()) else {
            throw DomainValidationError.invalidValue("example reference date")
        }
        UserDefaults.standard.set(latest, forKey: dateKey(spaceID))
        return latest
    }

    private func seededKey(_ spaceID: UUID) -> String {
        "native.overview.example-seeded.\(spaceID.uuidString)"
    }

    private func dateKey(_ spaceID: UUID) -> String {
        "native.overview.example-date.\(spaceID.uuidString)"
    }

    private func choiceKey(_ configuration: NativeStoreConfiguration) -> String {
        "native.first-launch.choice.\(configuration.spaceID.rawValue.uuidString)"
    }
}
