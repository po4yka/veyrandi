public import Foundation
public import Observation

@MainActor @Observable
public final class NativeSyncCare {
    public enum Removal: Sendable {
        case list(NativeSyncRemovalList)
        case kit(NativeSyncRemovalKit)
        case done(NativeSyncRemovalResult)
    }

    public private(set) var question: NativeSyncQuestion?
    public private(set) var pending: NativeSyncPendingRemoval?
    public private(set) var unconfirmed: [NativeSyncDevice] = []
    public private(set) var earlierCopies = 0
    public private(set) var otherCopies: [NativeSyncOtherCopy] = []
    public private(set) var joining: [NativeSyncOtherCopy] = []
    public private(set) var removal: Removal?
    public private(set) var failure: NativeSyncError?
    public private(set) var working = false
    public var selected: Set<UUID> = []
    public var withoutGrants = false
    @ObservationIgnored private var skipped: NativeSyncStatus?
    private let engine: NativeSyncEngine
    private let changed: @MainActor () async -> Void

    public init(engine: NativeSyncEngine, changed: @escaping @MainActor () async -> Void) {
        self.engine = engine
        self.changed = changed
    }

    public func load(_ status: NativeSyncStatus) async {
        guard !working else {
            skipped = status
            return
        }
        await read()
        guard status.enabled else {
            earlierCopies = 0
            otherCopies = []
            return
        }
        do {
            earlierCopies = try await engine.earlierCopies()
            let found = status.notices.contains(.otherCopy) ? try await engine.otherCopies() : []
            otherCopies = found + otherCopies.filter { !found.contains($0) }
        } catch {}
    }

    public func codes(of kit: NativeSyncRecoveryKit) async -> NativeSyncKitCodes? {
        do {
            return try await engine.codes(of: kit)
        } catch {
            failure = error as? NativeSyncError ?? .transport
            return nil
        }
    }

    public func startRemoval() async {
        await run {
            let list = try await engine.startRemoval(joining: joining)
            selected = list.selected
            withoutGrants = false
            removal = .list(list)
        }
    }

    public func continueRemoval() async {
        guard let pending else { return }
        if pending.confirmed {
            await completeRemoval()
        } else if pending.made != nil {
            await run { removal = .kit(try await engine.makeRemoval(removing: [], grants: false)) }
        } else {
            selected = pending.list.selected
            withoutGrants = false
            removal = .list(pending.list)
        }
    }

    public func makeRemoval() async {
        await run { removal = .kit(try await engine.makeRemoval(removing: selected, grants: !withoutGrants)) }
    }

    public func completeRemoval() async {
        await run {
            if removal == nil, pending?.confirmed == true, pending?.stepSixStarted == false {
                removal = .kit(try await engine.makeRemoval(removing: [], grants: false))
            }
            removal = .done(try await engine.completeRemoval())
            joining = []
            otherCopies = []
        }
    }

    public func cancelRemoval() async {
        let shown = pending?.made != nil
        await run {
            try await engine.cancelRemoval()
            removal = nil
        }
        if shown, failure == nil, pending == nil { failure = .removalNotDone }
    }

    public func closeRemoval() { removal = nil }

    public func clearFailure() { failure = nil }

    public func answerNo() async { await run { try await engine.answerNo() } }

    public func writeKeyRecords() async { await run { try await engine.writeKeyRecords() } }

    public func enter(_ text: String) async -> Bool {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        var done = false
        await run {
            let proof: NativeSyncKitProof =
                trimmed.uppercased().hasPrefix(NativeSyncRecoveryKit.prefix)
                ? .kit(try NativeSyncRecoveryKit(text: trimmed)) : .code(trimmed)
            switch try await engine.enterCopy(proof) {
            case .entered: break
            case .otherCopy(let copy): if !otherCopies.contains(copy) { otherCopies.append(copy) }
            }
            done = true
        }
        return done
    }

    public func refuse(_ copy: NativeSyncOtherCopy) async {
        await run {
            try await engine.refuseOtherCopy(copy)
            otherCopies.removeAll { $0 == copy }
            joining.removeAll { $0 == copy }
        }
    }

    public func joins(_ copy: NativeSyncOtherCopy) -> Bool { joining.contains(copy) }

    public func isSelected(_ id: UUID) -> Bool { selected.contains(id) }

    public func select(_ id: UUID, _ isOn: Bool) {
        if isOn { selected.insert(id) } else { selected.remove(id) }
    }

    public func join(_ copy: NativeSyncOtherCopy) {
        guard !joining.contains(copy), joining.count < NativeSyncEngine.joinLimit else { return }
        joining.append(copy)
    }

    public func deleteEarlierCopies() async {
        await run {
            try await engine.deleteEarlierCopies()
            earlierCopies = 0
        }
    }

    public func startAgain() async { await run { try await engine.startAgain() } }

    private func run(_ work: () async throws -> Void) async {
        guard !working else { return }
        working = true
        do {
            try await work()
            failure = nil
        } catch is CancellationError {
        } catch { failure = error as? NativeSyncError ?? .transport }
        await read()
        await changed()
        working = false
        if let status = skipped {
            skipped = nil
            await load(status)
        }
    }

    private func read() async {
        do {
            question = try await engine.question()
            pending = try await engine.pendingRemoval()
            unconfirmed = try await engine.unconfirmedDevices()
        } catch {}
    }
}
