import Foundation
import SwiftUI
import VeyrandiApplication
import VeyrandiCore
import VeyrandiIntegrations
import VeyrandiPersistence
import VeyrandiUI

/// The example has its own owner, space, files, and preferences. Personal stores are never seeded.
@MainActor
struct NativeFirstLaunchView: View {
    @State private var personal: NativeStoreConfiguration?
    @State private var selected: NativeStoreConfiguration?
    @State private var referenceDate: Date?
    @State private var valuationInstant: Date?
    @State private var example = false
    @State private var failed = false
    @State private var opening = false

    var body: some View {
        Group {
            if let selected {
                NativeAppView(configuration: selected, demoAction: exampleAction)
                    .id(selected.rootURL)
                    .environment(\.nativeOverviewReferenceDate, referenceDate)
                    .environment(\.nativeOverviewValuationInstant, valuationInstant)
            } else if failed {
                ContentUnavailableView {
                    if example {
                        Text(
                            "The example could not be opened. Your data is kept.",
                            bundle: VeyrandiTypography.localizationBundle)
                    } else {
                        Text("Your records could not be opened.", bundle: VeyrandiTypography.localizationBundle)
                    }
                } actions: {
                    Button {
                        Task { await open() }
                    } label: {
                        Text("Retry", bundle: VeyrandiTypography.localizationBundle)
                    }
                }
            } else {
                ProgressView()
            }
        }
        .safeAreaInset(edge: .top, spacing: 0) {
            if example, selected == nil {
                NativeOverviewDemoBanner(action: startOwn, disabled: personal == nil || opening)
            }
        }
        .task { if selected == nil { await open() } }
    }

    private var exampleAction: (() -> Void)? {
        guard example else { return nil }
        return { startOwn() }
    }

    private func open() async {
        guard !opening else { return }
        opening = true; failed = false
        defer { opening = false }
        do {
            let base = try NativeStoreConfiguration.current()
            personal = base
            let choice = UserDefaults.standard.bool(forKey: choiceKey(base))
            let existing = [base.url, base.rootURL.appending(path: "local-registry.sqlite")]
                .contains { FileManager.default.fileExists(atPath: $0.path) }
            let test = base.isolatedNamespace != nil
            let requestExample = ProcessInfo.processInfo.arguments.contains("-native-test-demo")
            guard !choice, !existing, !test || requestExample else { selected = base; return }
            example = true
            let demonstration = try NativeStoreConfiguration.demonstration(beside: base)
            let prepared = try await prepareExample(demonstration)
            referenceDate = prepared.day
            valuationInstant = prepared.instant
            selected = demonstration
        } catch { failed = true }
    }

    private func prepareExample(_ configuration: NativeStoreConfiguration) async throws -> (day: Date, instant: Date) {
        let sample = try NativeOverviewSampleDataset(
            scope: .init(ownerID: configuration.localOwner.id, spaceID: configuration.spaceID),
            deviceID: configuration.deviceID)
        let completionKey = "native.overview.example-seeded.\(configuration.spaceID.rawValue.uuidString)"
        if !UserDefaults.standard.bool(forKey: completionKey) {
            try await seedInitialExample(configuration, sample: sample)
            try Task.checkCancellation()
            UserDefaults.standard.set(true, forKey: completionKey)
        }
        try Task.checkCancellation()
        let calendar = Calendar(identifier: .gregorian)
        guard
            let day = calendar.date(
                from: .init(
                    year: sample.referenceDate.year,
                    month: sample.referenceDate.month, day: sample.referenceDate.day, hour: 12))
        else {
            throw DomainValidationError.invalidValue("example presentation date")
        }
        return (day, sample.referenceInstant)
    }

    private func seedInitialExample(
        _ configuration: NativeStoreConfiguration, sample: NativeOverviewSampleDataset
    ) async throws {
        let registry = try await configuration.registry()
        let accepted = try await registry.read()
        guard let initial = accepted.books.first(where: { $0.spaceID == configuration.spaceID }) else {
            throw DomainValidationError.conflict
        }
        var designated = configuration
        designated.selectedBook = initial
        let services = try await designated.open()
        _ = try await sample.seed(repository: services.ledger, overviewStore: services.overview)
        let preferences = try await configuration.personServices()
        let currency = try await preferences.currency.read()
        if currency.reportingCurrency == nil {
            _ = try await preferences.currency.chooseReportingCurrency(.eur, expectedRevision: currency.revision)
        }
    }

    private func startOwn() {
        guard let personal, !opening else { return }
        UserDefaults.standard.set(true, forKey: choiceKey(personal))
        // The example never mounts again, so its daily reminder could not be turned off later.
        if let namespace = selected?.isolatedNamespace, namespace != personal.isolatedNamespace {
            Task {
                try? await UserNotificationsDailyLoggingCenter(isolatedTestNamespace: namespace).removeDailyLogging()
            }
        }
        referenceDate = nil; valuationInstant = nil; example = false; failed = false; selected = personal
    }
    private func choiceKey(_ configuration: NativeStoreConfiguration) -> String {
        "native.overview.start-own.\(configuration.spaceID.rawValue.uuidString)"
    }
}

/// In the financial mount this inherits the person's language, appearance, privacy cover, and lock.
@MainActor
struct NativeOverviewDemoBanner: View {
    @Environment(\.nativeOverviewReferenceDate) private var referenceDate
    @Environment(\.dynamicTypeSize) private var textSize
    @State private var detailsExpanded = false
    let action: () -> Void
    var disabled = false
    var body: some View {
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
        .padding(.horizontal, 16).padding(.vertical, 8)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.background.secondary, in: RoundedRectangle(cornerRadius: 16))
    }
    private var label: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("Example data", bundle: VeyrandiTypography.localizationBundle)
                .font(.subheadline.bold()).accessibilityIdentifier("native.overview.demo.label")
            if let referenceDate {
                Text(referenceDate, format: exampleDateFormat)
                    .font(.caption).foregroundStyle(
                        Color("ShellSecondaryLabel", bundle: VeyrandiTypography.localizationBundle))
            }
        }
    }
    private var exampleDateFormat: Date.FormatStyle {
        textSize.isAccessibilitySize ? .dateTime.day().month(.abbreviated) : .dateTime.day().month(.abbreviated).year()
    }
    private var startButton: some View {
        Button(action: action) {
            Text("Start with my data", bundle: VeyrandiTypography.localizationBundle)
                .font(.subheadline).frame(minHeight: 44)
        }
        .buttonStyle(.bordered).disabled(disabled)
        .accessibilityIdentifier("native.overview.demo.startOwn")
    }
}
