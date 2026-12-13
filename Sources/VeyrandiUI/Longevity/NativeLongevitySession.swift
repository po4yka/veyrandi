public import SwiftUI
public import VeyrandiApplication
public import VeyrandiCore

@MainActor
@Observable
public final class NativeLongevitySession {
    private let writer: NativeLongevityWriter
    private var revision = 0
    public private(set) var model: NativeLongevityModel
    public private(set) var check: NativeLifeTableCheck?
    public private(set) var personalSleepMinutes: Int?
    public private(set) var sleepRequested = false
    private let retrieve: (@Sendable (FinancialDate) async throws -> NativeEurostatRelease)?
    private let sleep: (any NativeSleepSource)?
    private let now: @Sendable () -> Date

    public init(
        model: NativeLongevityModel, retrieve: (@Sendable (FinancialDate) async throws -> NativeEurostatRelease)? = nil,
        sleep: (any NativeSleepSource)? = nil, now: @escaping @Sendable () -> Date
    ) {
        self.model = model
        writer = NativeLongevityWriter(model: model)
        self.retrieve = retrieve
        self.sleep = sleep
        self.now = now
    }

    func instant(_ reference: Date?) -> Date { reference ?? now() }

    public var canReadSleep: Bool { sleep?.isAvailable == true }

    private func update<Value: Sendable>(
        _ edit: @Sendable (inout NativeLongevityModel) -> Value
    ) async -> Value {
        let (version, snapshot, result) = await writer.apply(edit)
        if revision < version {
            revision = version
            model = snapshot
        }
        return result
    }

    public func setBase(_ base: LifeTimeBase) async { await update { $0.setBase(base) } }

    public func reload() async {
        await update { $0.reload() }
        if model.storage != .unavailable {
            await refresh(now: now())
            await loadSleep()
        }
    }

    public func requestSleep() async {
        guard let sleep, model.base == .wakingHours else { return }
        do {
            try await sleep.requestAccess()
        } catch {
            NativeFailureLog.record("sleep access", error)
        }
        await loadSleep()
    }

    public func loadSleep() async {
        guard let sleep, model.base == .wakingHours else { return }
        sleepRequested = await sleep.accessRequested()
        personalSleepMinutes = await NativePersonalSleep.meanMinutes(from: sleep, now: now())
    }

    public func denominator(on day: FinancialDate?) -> Result<LifeTimeDenominator, TimeUseGap>? {
        guard let day, model.profile != nil else { return nil }
        return model.denominator(on: day, personalSleepMinutes: personalSleepMinutes)
    }

    public func save(
        _ profile: LongevityProfile, now: Date, zone: TimeZone = .current
    ) async -> NativeLongevityInvalid? {
        await update { $0.save(profile, now: now, zone: zone) }
    }

    public func canCheck(_ table: LifeTable) -> Bool { retrieve != nil && table.source == .eurostat }

    public func checkForNewerTables(zone: TimeZone = .current) async {
        guard let retrieve, check != .checking else { return }
        check = .checking
        do {
            let instant = now()
            guard let day = NativeLongevityModel.day(instant, in: zone) else { check = .failed; return }
            let release = try await retrieve(day)
            try Task.checkCancellation()
            check = await update { $0.retrieve(release, now: instant, zone: zone) }
        } catch {
            NativeFailureLog.record("life table retrieval", error)
            check = .failed
        }
    }

    public func refresh(now: Date, zone: TimeZone = .current) async {
        await update { $0.refresh(now: now, zone: zone) }
    }

    public func delete() async {
        await update { $0.delete() }
        if model.profile == nil { personalSleepMinutes = nil }
    }

    public func setShowsCount(_ shows: Bool) async { await update { $0.setShowsCount(shows) } }

    public func setWidget(_ enabled: Bool) async { await update { $0.setWidget(enabled) } }

    public func setReminder(_ schedule: SystemSurfaceLifeTimeSource.Schedule?) async {
        await update { $0.setReminder(schedule) }
    }

    public func answerOffer() async { await update { $0.answerOffer() } }

    public func markOverviewOffered() async { await update { $0.markOverviewOffered() } }

    public func estimate(on day: FinancialDate?) -> LongevityEstimate? {
        guard let day, case .success(let estimate) = model.estimate(on: day) else { return nil }
        return estimate
    }

    public func healthyYears(on day: FinancialDate?) -> Result<HealthyYears, HealthyYearsGap>? {
        guard let day, model.profile != nil else { return nil }
        return model.healthyYears(on: day)
    }

    public func healthyShare(ofHours hours: ExactRational, on day: FinancialDate?) -> LifeTimeShare? {
        guard case .success(let healthy) = healthyYears(on: day) else { return nil }
        do {
            return try LifeTimeShare(hours: hours, healthy: healthy)
        } catch {
            NativeFailureLog.record("healthy-years share", error)
            return nil
        }
    }

    public func shareBase(on day: FinancialDate?) -> LifeTimeDenominator {
        guard case .success(let denominator) = denominator(on: day) else { return .allHours }
        return denominator
    }

    public func share(ofHours hours: ExactRational, on day: FinancialDate?) -> LifeTimeShare? {
        guard let estimate = estimate(on: day) else { return nil }
        do {
            return try LifeTimeShare(hours: hours, estimate: estimate, denominator: shareBase(on: day))
        } catch {
            NativeFailureLog.record("life-time share", error)
            return nil
        }
    }
}

private actor NativeLongevityWriter {
    var model: NativeLongevityModel
    var revision = 0

    init(model: NativeLongevityModel) { self.model = model }

    func apply<Value: Sendable>(
        _ edit: @Sendable (inout NativeLongevityModel) -> Value
    ) -> (Int, NativeLongevityModel, Value) {
        let result = edit(&model)
        revision += 1
        return (revision, model, result)
    }
}

extension EnvironmentValues {
    @Entry public var nativeLongevity: NativeLongevitySession?
}

extension View {
    public func nativeLongevity(_ session: NativeLongevitySession?) -> some View {
        environment(\.nativeLongevity, session)
    }
}

#if os(iOS)
    extension NativeLongevitySession {
        func financialDay(_ reference: Date?) -> FinancialDate? { NativeFinancialDay.from(instant(reference)) }
    }
#endif
