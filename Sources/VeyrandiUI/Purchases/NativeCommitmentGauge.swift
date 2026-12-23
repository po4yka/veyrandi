#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeCommitmentGauge: View {
        struct Shares: Hashable {
            var spent = 0.0
            var forecast = 0.0
            var limit = 1.0
            var next = 1.0
            var known = true

            static let empty = Shares()
            static let unknown = Shares(known: false)
        }

        let shares: Shares
        @CommitmentThread private var paint
        @Environment(\.nativePalette) private var palette
        @Environment(\.accessibilityReduceMotion) private var reduceMotion

        var body: some View {
            NativeCommitmentGaugeDrawing(
                spent: shares.spent, forecast: shares.forecast, limit: shares.limit, next: shares.next, paint: paint,
                known: shares.known, negative: OverviewColors(palette: palette).negative
            )
            .commitmentRedraw(shares)
            .animation(Motion.settle(reduceMotion ? Motion.reduced : Motion.medium), value: shares)
            .accessibilityHidden(true)
        }
    }

    extension NativeCommitmentGauge.Shares {
        init(_ status: NativeCapStatus, next raised: Money?) {
            func number(_ total: NativeNetTotal?) -> Double {
                guard case .value(let money)? = total else { return 0 }
                return number(money)
            }
            func number(_ money: Money) -> Double {
                OverviewChartGeometry.value(ExactQuantity(value: ExactRational(money.amount), unit: .scalar)) ?? 0
            }
            guard case .value = status.spent else { self = .unknown; return }
            let spent = number(status.spent)
            let crosses = status.over == nil && status.forecastOver != nil
            let forecast = crosses ? max(number(status.forecast), spent) : spent
            let limit = number(status.limit)
            let next = max(raised.map(number) ?? limit, limit)
            let scale = max(forecast, next)
            guard scale > 0 else { self = .empty; return }
            self.init(spent: spent / scale, forecast: forecast / scale, limit: limit / scale, next: next / scale)
        }
    }

    struct NativeCommitmentGaugeDrawing: View, Animatable {
        var spent: Double
        var forecast: Double
        var limit: Double
        var next: Double
        let paint: LumenThreadPaint
        var known = true
        let negative: Color

        var animatableData: AnimatablePair<AnimatablePair<Double, Double>, AnimatablePair<Double, Double>> {
            get { .init(.init(spent, forecast), .init(limit, next)) }
            set {
                spent = newValue.first.first; forecast = newValue.first.second
                limit = newValue.second.first; next = newValue.second.second
            }
        }

        var body: some View {
            Canvas { [self] context, size in
                let strand = NativeCommitmentStrand(paint: paint, size: size)
                let reach = max(forecast, spent)
                let over = spent - limit > 0.001
                context.stroke(
                    strand.thread(reach, limit), with: strand.ahead, style: known ? paint.style() : strand.dashed)
                if next - limit > 0.001 {
                    context.stroke(strand.thread(max(reach, limit), next), with: strand.ahead, style: strand.dashed)
                    context.stroke(
                        strand.tick(next, lines: NativeCommitmentStrand.post), with: strand.ahead, style: strand.dashed)
                }
                if forecast - spent > 0.001 {
                    context.stroke(strand.thread(spent, forecast), with: .color(paint.tint), style: strand.dashed)
                }
                context.stroke(
                    strand.thread(0, min(spent, limit)), with: .color(paint.tint), style: paint.style(lit: true))
                if over {
                    context.stroke(strand.thread(limit, spent), with: .color(negative), style: paint.style(lit: true))
                }
                context.stroke(
                    strand.tick(limit, lines: NativeCommitmentStrand.post), with: .color(paint.ink),
                    style: paint.style(lit: true))
                if spent > 0 { paint.head(at: strand.point(spent), color: over ? negative : paint.tint, in: &context) }
            }
            .commitmentStrand(paint)
        }
    }
#endif
