public import SwiftUI
public import VeyrandiApplication
public import VeyrandiCore

@MainActor
@Observable
public final class NativeLongevitySession {
    public private(set) var model: NativeLongevityModel

    public init(model: NativeLongevityModel) {
        self.model = model
    }

    public func save(
        country: String, birthYear: Int, choice: LifeTableChoice, now: Date, zone: TimeZone = .current
    ) -> NativeLongevityInvalid? {
        model.save(country: country, birthYear: birthYear, choice: choice, now: now, zone: zone)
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
