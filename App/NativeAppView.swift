import Foundation
import SwiftUI
import VeyrandiCore
import VeyrandiPersistence
import VeyrandiUI

/// Composes concrete local services. No view constructs a database or provider client.
@MainActor
struct NativeAppView: View {
    @State private var shell = ShellState(space: .personal(locale: .current))
    @State private var ledger: NativeLedgerSession?
    @State private var appearance: NativeAppearanceSession?
    @State private var failed = false
    @State private var opening = false

    var body: some View {
        Group {
            if let ledger {
                AppShell(state: shell, ledger: ledger)
            } else if failed {
                ContentUnavailableView {
                    Label {
                        Text("Your records could not be opened.", bundle: VeyrandiTypography.localizationBundle)
                    } icon: {
                        Image(systemName: "exclamationmark.circle")
                    }
                } actions: {
                    Button {
                        Task { await open() }
                    } label: {
                        Text("Retry", bundle: VeyrandiTypography.localizationBundle)
                    }
                    .disabled(opening)
                }
            } else {
                ProgressView()
            }
        }
        .privacyCover(state: shell)
        .nativeAppearance(appearance)
        .task { if ledger == nil { await open() } }
    }

    private func open() async {
        guard !opening, ledger == nil else { return }
        opening = true
        defer { opening = false }
        failed = false
        do {
            let configuration = try NativeStoreConfiguration.current()
            let repository = try await configuration.open()
            try Task.checkCancellation()
            let appearance = NativeAppearanceSession(store: repository.appearance)
            await appearance.load()
            self.appearance = appearance
            ledger = NativeLedgerSession(
                repository: repository.ledger, draftStore: repository.drafts,
                spaceID: configuration.spaceID, deviceID: configuration.deviceID)
        } catch {
            failed = true
        }
    }
}

private struct NativeStoreConfiguration: Sendable {
    let url: URL
    let spaceID: SpaceID
    let deviceID: UUID

    static func current() throws -> Self {
        let support = try FileManager.default.url(
            for: .applicationSupportDirectory, in: .userDomainMask, appropriateFor: nil, create: true)
        #if DEBUG
            let args = ProcessInfo.processInfo.arguments
            if let index = args.firstIndex(of: "-native-test-store") {
                guard args.indices.contains(index + 1), let identity = UUID(uuidString: args[index + 1]) else {
                    throw DomainValidationError.invalidValue("test store identity")
                }
                return Self(
                    url: support.appending(path: "NativeUITests/\(identity.uuidString)/ledger.sqlite"),
                    spaceID: SpaceID(identity), deviceID: identity)
            }
        #endif
        return try Self(
            url: support.appending(path: "Veyrandi/ledger.sqlite"),
            spaceID: SpaceID(identifier("native.personal-space")), deviceID: identifier("native.device"))
    }

    private static func identifier(_ key: String) throws -> UUID {
        if let stored = UserDefaults.standard.string(forKey: key) {
            guard let id = UUID(uuidString: stored) else { throw DomainValidationError.invalidValue("local identity") }
            return id
        }
        let id = UUID()
        UserDefaults.standard.set(id.uuidString, forKey: key)
        return id
    }

    @concurrent
    func open() async throws -> NativeAppearanceServices {
        try FileManager.default.createDirectory(
            at: url.deletingLastPathComponent(), withIntermediateDirectories: true,
            attributes: [.protectionKey: FileProtectionType.completeUntilFirstUserAuthentication])
        return try NativeAppearanceServices(
            ledger: SwiftDataLedgerRepository(storeURL: url, spaceID: spaceID),
            drafts: SwiftDataEntryDraftStore(
                storeURL: url.deletingLastPathComponent().appending(path: "entry-drafts.sqlite"), spaceID: spaceID),
            appearance: SwiftDataAppearanceStore(
                storeURL: url.deletingLastPathComponent().appending(path: "appearance.sqlite"))
        )
    }
}

private struct NativeAppearanceServices: Sendable {
    let ledger: SwiftDataLedgerRepository
    let drafts: SwiftDataEntryDraftStore
    let appearance: SwiftDataAppearanceStore
}
