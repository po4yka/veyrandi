import AppIntents
import Foundation
import SwiftUI
import UIKit
import VeyrandiApplication
import VeyrandiCore
import VeyrandiIntegrations
import VeyrandiUI

@MainActor
struct SystemSurfaceHostInput {
    let shell: ShellState
    let ledger: NativeLedgerSession?
    let currency: NativeCurrencySession?
    let overview: NativeOverviewContentSession?
    let notifications: NativeNotificationSession?
    let lock: AppLockSession
    let locale: Locale
    let namespace: UUID?
    let example: Bool
    let palette: NativePalette
    let localBooks: NativeLocalBooksSession?
    let otherSpaces: SystemSurfaceOtherSpaces?
}

@MainActor
struct SystemSurfaceHost: ViewModifier {
    private struct Trigger: Hashable {
        let basis: CalculationReadBasis?
        let spaceName: String
        let currency: NativeCurrencyPreferences?
        let overview: NativeOverviewState?
        let hidden: Bool
        let lockPreference: AppLockPreference
        let locked: Bool
        let preferences: SystemSurfacePreferences
        let locale: String
        let authorization: NativeNotificationAuthorization?
        let example: Bool
        let palette: NativePalette
    }

    let input: SystemSurfaceHostInput
    @State private var session: NativeSystemSurfaceSession
    @State private var publisher: SystemSurfacePublisher
    @State private var inbox = SystemSurfaceLinkInbox.shared
    @State private var entryRequests = NativeAutomationEntryInbox.shared
    @State private var entryRequestFailed = false
    @State private var mountedBook = false
    @State private var others: [SystemSurfaceSnapshotBuilder.OtherSpace] = []
    @State private var activations = 0
    @State private var switchingSpace = false
    @Environment(\.scenePhase) private var scenePhase

    init(_ input: SystemSurfaceHostInput) {
        self.input = input
        _session = State(
            initialValue: NativeSystemSurfaceSession(
                preferences: SystemSurfacePreferenceStore.read(namespace: input.namespace))
        )
        _publisher = State(initialValue: SystemSurfacePublisher(namespace: input.namespace))
    }

    private var trigger: Trigger {
        Trigger(
            basis: input.ledger?.financialRead?.basis, spaceName: input.shell.capturedSpace.name,
            currency: input.currency?.value, overview: input.overview?.value, hidden: input.shell.amountsHidden,
            lockPreference: input.lock.preference, locked: input.lock.isLocked, preferences: session.preferences,
            locale: input.locale.identifier, authorization: input.notifications?.status?.authorization,
            example: input.example, palette: input.palette)
    }

    private struct OtherSpacesKey: Hashable {
        let mounted: UUID?
        let activations: Int
        let names: [String]
    }

    private static let timeChange = NotificationCenter.default.publisher(
        for: UIApplication.significantTimeChangeNotification)

    private var mountedShell: ObjectIdentifier? {
        input.ledger.map { _ in ObjectIdentifier(input.shell) }
    }

    func body(content: Content) -> some View {
        routing(publishing(content))
    }

    private func publishing(_ content: Content) -> some View {
        content
            .nativeSystemSurfaces(session)
            .onChange(of: trigger, initial: true) { old, new in
                if SystemSurfaceDisplay.revokesSnapshot(
                    appLocked: new.lockPreference.isEnabled || new.locked, wasHidden: old.hidden, isHidden: new.hidden)
                {
                    publisher.invalidate()
                }
                publish()
            }
            .onChange(of: session.preferences) {
                SystemSurfacePreferenceStore.persist(session.preferences, namespace: input.namespace)
            }
            .onChange(of: scenePhase) {
                if scenePhase == .active {
                    activations += 1
                    publish()
                }
            }
            .task(
                id: OtherSpacesKey(
                    mounted: input.ledger?.spaceID.rawValue, activations: activations,
                    names: (input.localBooks?.value?.books ?? []).map(\.name))
            ) {
                let read = input.example ? [] : await input.otherSpaces?.read() ?? []
                guard !Task.isCancelled else { return }
                others = read
                publish()
            }
            .onReceive(NotificationCenter.default.publisher(for: .NSSystemTimeZoneDidChange)) { _ in publish() }
            .onReceive(Self.timeChange) { _ in publish() }
    }

    private func openEntryRequests() {
        guard !input.example, !input.lock.shouldCover, let ledger = input.ledger, let book = ledger.book else { return }
        #if DEBUG
            NativeAutomationTesting.submitOnce(book: book, namespace: input.namespace)
        #endif
        let requests = entryRequests.take(spaceID: book.spaceID.rawValue)
        guard !requests.isEmpty else { return }
        let shell = input.shell
        let locale = input.locale
        let inbox = entryRequests
        Task {
            var last: UUID?
            var finished: [NativeAutomationEntryRequest] = []
            for request in requests {
                let draft: NativeEntryDraft
                do {
                    draft = try request.draft(in: book, locale: locale)
                } catch {
                    entryRequestFailed = true
                    finished.append(request)
                    continue
                }
                do {
                    try await ledger.draftStore.save(draft)
                    last = draft.id
                    inbox.finished([request])
                } catch {
                    entryRequestFailed = true
                }
            }
            inbox.finished(finished)
            if let last { shell.openEntryReview(draftID: last) }
        }
    }

    private func openPendingLink() {
        guard !input.lock.shouldCover, let ledger = input.ledger, let link = inbox.pending, !switchingSpace,
            ledger.financialRead != nil
        else { return }
        let mounted = ledger.spaceID.rawValue
        let spaces = input.localBooks?.value.map { Set($0.books.map(\.spaceID.rawValue)).subtracting([mounted]) }
        let canLeave =
            !input.example && input.shell.sheet == nil && input.localBooks?.isBusy == false
            && !ledger.isSaving && !ledger.isLoading
        guard
            let target = SystemSurfaceLinkTarget.resolveWhenReady(
                link, mountedSpaceID: mounted, otherSpaces: spaces, canLeaveSpace: canLeave)
        else { return }
        if case .space(let space) = target, let books = input.localBooks {
            switchingSpace = true
            Task {
                await books.prepare(spaceID: SpaceID(space))
                var opened = false
                if books.review?.target.spaceID == SpaceID(space) { opened = await books.acceptSelection() }
                if !opened, !ledger.isSaving, !ledger.isLoading, inbox.pending == link { _ = inbox.take() }
                switchingSpace = false
            }
            return
        }
        _ = inbox.take()
        input.shell.open(link, mountedSpaceID: mounted, book: ledger.book)
    }

    private func publish() {
        input.shell.willHideAmounts = publisher.invalidate
        guard let publication = publication(hidden: input.shell.amountsHidden) else { return }
        publisher.publish(publication, preferences: session.preferences, locale: input.locale)
    }

    private func publication(hidden: Bool) -> SystemSurfacePublication? {
        NSTimeZone.resetSystemTimeZone()
        let now = Date()
        let timeZone = TimeZone.current
        guard let today = SystemSurfaceDisplay.financialDay(now, timeZone: timeZone) else { return nil }
        let appLocked = input.lock.preference.isEnabled
        if input.ledger != nil { mountedBook = true }
        let publication: SystemSurfacePublication
        if !input.example, let read = input.ledger?.financialRead, let currency = input.currency?.value {
            publication = .space(
                .init(
                    read: read, spaceName: input.shell.capturedSpace.name, currency: currency,
                    overview: input.overview?.value, today: today, firstWeekday: input.locale.calendar.firstWeekday,
                    timeZone: timeZone, now: now, localeIdentifier: input.locale.identifier, amountsHidden: hidden,
                    appLocked: appLocked, palette: input.palette,
                    otherSpaces: others.filter { $0.read.basis.spaceID != read.basis.spaceID }))
        } else {
            publication = .unavailable(
                .noSpace,
                .init(
                    appLocked: appLocked, day: today, timeZone: timeZone, now: now,
                    localeIdentifier: input.locale.identifier, amountsHidden: hidden,
                    keepsCatalog: !appLocked && !input.example && (input.ledger != nil || !mountedBook),
                    palette: input.palette))
        }
        return publication
    }
}

extension SystemSurfaceHost {
    private func routing(_ view: some View) -> some View {
        view
            .onChange(of: inbox.pending, initial: true) { openPendingLink() }
            .onChange(of: mountedShell) { openPendingLink() }
            .onChange(of: switchingSpace) { if !switchingSpace { openPendingLink() } }
            .onChange(of: entryRequests.pending, initial: true) { openEntryRequests() }
            .alert(
                Text("This record could not be prepared. Nothing was saved.", tableName: "AppIntents"),
                isPresented: $entryRequestFailed
            ) {}
            .onChange(of: input.localBooks?.value) { openPendingLink() }
            .onChange(of: input.localBooks?.isBusy) { openPendingLink() }
            .onChange(of: input.ledger?.isSaving) { openPendingLink() }
            .onChange(of: input.ledger?.isLoading) { openPendingLink() }
            .onChange(of: input.shell.sheet) { openPendingLink() }
            .onChange(of: input.ledger?.financialRead?.basis) {
                openPendingLink()
                openEntryRequests()
            }
            .onChange(of: input.lock.shouldCover) {
                openPendingLink()
                openEntryRequests()
            }
            .nativeTestCatalogSignal(input.ledger?.spaceID.rawValue)
    }
}

@MainActor
final class SystemSurfacePublisher {
    private let writer = SystemSurfaceSnapshotWriter()
    private let reminders: any NativeUpcomingDueCenter
    private let warnings: any NativeBudgetWarningCenter
    private var task: Task<Void, Never>?
    private let namespace: UUID?
    private var revokedNotificationDetails = false

    init(namespace: UUID?) {
        self.namespace = namespace
        reminders = UserNotificationsUpcomingDueCenter(isolatedTestNamespace: namespace)
        warnings = UserNotificationsBudgetWarningCenter(isolatedTestNamespace: namespace)
    }

    func invalidate() {
        task?.cancel()
        SystemSurfaceSnapshotWriter.invalidate()
    }

    private static func signalCatalog(_ publication: SystemSurfacePublication) {
        #if DEBUG
            if case .space(let input) = publication, !input.appLocked {
                NativeAutomationCatalogSignal.shared.written(spaceID: input.read.ledger.spaceID.rawValue)
            }
        #endif
    }

    func publish(_ publication: SystemSurfacePublication, preferences: SystemSurfacePreferences, locale: Locale) {
        let previous = task
        previous?.cancel()
        let generation = SystemSurfaceSnapshotWriter.generation
        let writer = self.writer
        task = Task {
            await previous?.value
            guard !Task.isCancelled else { return }
            await revokeNotificationDetails()
            guard !Task.isCancelled else { return }
            let published: SystemSurfacePublished
            do {
                published = try await writer.publish(publication, generation: generation)
            } catch {
                NativeFailureLog.record("system surface publish", error)
                return
            }
            guard !Task.isCancelled else { return }
            Self.signalCatalog(publication)
            await announce(published, preferences: preferences, locale: locale)
        }
    }

    private func revokeNotificationDetails() async {
        guard !revokedNotificationDetails else { return }
        do {
            try await NativeFinancialNotificationPrivacy.revoke(namespace: namespace)
            revokedNotificationDetails = true
        } catch {
            NativeFailureLog.record("notification privacy revoke", error)
        }
    }

    private func announce(
        _ published: SystemSurfacePublished, preferences: SystemSurfacePreferences, locale: Locale
    ) async {
        let snapshot = published.snapshot
        let appLocked = snapshot.state == .locked
        let timeZone = TimeZone(identifier: snapshot.timeZoneID) ?? .current
        let activity = SystemSurfaceTripActivity.content(
            appLocked ? nil : published.content, day: snapshot.day, now: snapshot.generatedAt,
            palette: snapshot.palette)
        var trip: SystemSurfaceLiveActivity.Trip?
        if let content = published.content, let activity, let value = content.trip {
            trip = .init(tripID: value.tripID, spaceID: content.spaceID, content: activity)
        }
        guard !Task.isCancelled else { return }
        await SystemSurfaceLiveActivity.apply(
            trip, now: snapshot.generatedAt, timeZone: timeZone,
            foreground: UIApplication.shared.applicationState == .active)
        VeyrandiShortcuts.updateAppShortcutParameters()
        guard !Task.isCancelled else { return }
        let due = SystemSurfaceDueReminder.reminders(
            published.content, day: snapshot.day, amountsHidden: snapshot.amountsHidden,
            appLocked: appLocked, showAmounts: false, plan: .init(preferences))
        do {
            try await reminders.replaceUpcomingDue(
                due, locale: locale, timeZone: timeZone, now: snapshot.generatedAt)
        } catch {
            NativeFailureLog.record("system surface due reminders", error)
        }
        if preferences.budgetWarnings, let content = published.content, !Task.isCancelled {
            let over = SystemSurfaceBudgetWarning.warnings(
                content.budgets, spaceID: content.spaceID, appLocked: appLocked,
                showAmounts: false)
            do {
                try await warnings.send(over, locale: locale)
            } catch {
                NativeFailureLog.record("system surface budget warnings", error)
            }
        }
    }
}

extension View {
    func systemSurfaces(_ input: SystemSurfaceHostInput) -> some View {
        modifier(SystemSurfaceHost(input))
    }

    @ViewBuilder
    fileprivate func nativeTestCatalogSignal(_ space: UUID?) -> some View {
        #if DEBUG
            overlay(alignment: .topLeading) {
                if let space, NativeAutomationCatalogSignal.shared.spaceID == space {
                    Color.clear.frame(width: 1, height: 1)
                        .accessibilityElement()
                        .accessibilityIdentifier("native.test.surfaces.catalog")
                        .allowsHitTesting(false)
                }
            }
        #else
            self
        #endif
    }
}
