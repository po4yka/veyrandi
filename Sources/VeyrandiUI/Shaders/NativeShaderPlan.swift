import VeyrandiApplication

enum NativeShaderPlan {
    static let frostDuration = Motion.seconds(Motion.short)
    static let pageFrostRadius: Double = 3.2
    static let inkDuration = Motion.seconds(Motion.medium)
    static let lensRadius: Double = 18
    static let lensScale: Double = 1.35
    static let sweepPeriod: Double = 1.2
    static let sweepOpacity: Double = 0.12
    static let sweepStillPhase: Double = 0.4

    static func playsFrost(wasHidden: Bool, isHidden: Bool) -> Bool {
        wasHidden && !isHidden
    }

    static func playsUnlockFrost(wasLocked: Bool, isLocked: Bool) -> Bool {
        wasLocked && !isLocked
    }

    static func playsInkBleed(
        from previous: NativeBudgetBarShares.Status?, to current: NativeBudgetBarShares.Status
    ) -> Bool {
        previous == .within && current == .over
    }

    enum Run: Equatable {
        case still
        case now
        case held
    }

    static func run(plays: Bool, held: Bool) -> Run {
        guard plays else { return .still }
        return held ? .held : .now
    }

    static func lensSampleOffset(radius: Double = lensRadius, scale: Double = lensScale) -> Double {
        radius * (1 - 1 / scale)
    }

    static func sweepPhase(elapsed: Double, reduceMotion: Bool) -> Double {
        guard !reduceMotion else { return sweepStillPhase }
        let wrapped = elapsed.truncatingRemainder(dividingBy: sweepPeriod)
        return (wrapped < 0 ? wrapped + sweepPeriod : wrapped) / sweepPeriod
    }

    static func fraction(elapsed: Double?, duration: Double) -> Double {
        guard let elapsed, duration > 0 else { return 1 }
        return min(1, max(0, elapsed / duration))
    }
}
