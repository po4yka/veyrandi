public import SwiftUI
public import VeyrandiApplication
public import VeyrandiCore

@MainActor
@Observable
public final class NativeLongevitySession {
    public private(set) var model: NativeLongevityModel
    public private(set) var check: NativeLifeTableCheck?
    private let retrieve: (@Sendable () async throws -> Data)?

    public init(model: NativeLongevityModel, retrieve: (@Sendable () async throws -> Data)? = nil) {
        self.model = model
        self.retrieve = retrieve
    }

    public func save(_ profile: LongevityProfile, now: Date, zone: TimeZone = .current) -> NativeLongevityInvalid? {
        model.save(profile, now: now, zone: zone)
    }

    public func canCheck(_ table: LifeTable) -> Bool { retrieve != nil && table.source == .eurostat }

    public func checkForNewerTables(now: @Sendable () -> Date = Date.init, zone: TimeZone = .current) async {
        guard let retrieve, check != .checking else { return }
        check = .checking
        do {
            let response = try await retrieve()
            check = model.retrieve(response, now: now(), zone: zone)
        } catch {
            NativeFailureLog.record("life table retrieval", error)
            check = .failed
        }
    }

    public func refresh(now: Date, zone: TimeZone = .current) { model.refresh(now: now, zone: zone) }

    public func delete() { model.delete() }

    public func setShowsCount(_ shows: Bool) { model.setShowsCount(shows) }

    public func setWidget(_ enabled: Bool) { model.setWidget(enabled) }

    public func setReminder(_ schedule: SystemSurfaceLifeTimeSource.Schedule?) { model.setReminder(schedule) }

    public func answerOffer() { model.answerOffer() }

    public func markOverviewOffered() { model.markOverviewOffered() }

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

    public func share(ofHours hours: ExactRational, on day: FinancialDate?) -> LifeTimeShare? {
        guard let estimate = estimate(on: day) else { return nil }
        do {
            return try LifeTimeShare(hours: hours, estimate: estimate)
        } catch {
            NativeFailureLog.record("life-time share", error)
            return nil
        }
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
