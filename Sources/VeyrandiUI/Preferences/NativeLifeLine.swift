#if os(iOS)
    import SwiftUI
    import VeyrandiPresentation

    struct NativeLifeLineScale: Hashable {
        let age: Double
        let low: Double
        let median: Double
        let high: Double
        let free: Double?

        init(age: Int, low: Int, median: Int, high: Int, independence years: Double?) {
            let end = max(1, Double(age + high))
            self.age = Double(age) / end
            self.low = Double(age + low) / end
            self.median = Double(age + median) / end
            self.high = 1
            free = years.flatMap { $0.isFinite && $0 >= 0 && Double(age) + $0 <= end ? (Double(age) + $0) / end : nil }
        }
    }

    struct NativeLifeLine: View {
        let scale: NativeLifeLineScale
        @State private var shown: NativeLifeLineScale?
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @Environment(\.colorScheme) private var scheme
        @Environment(\.colorSchemeContrast) private var contrast
        @Environment(\.layoutDirection) private var direction
        @Environment(\.nativePalette) private var palette
        @ScaledMetric(relativeTo: .body) private var flag: CGFloat = 18
        @ScaledMetric(relativeTo: .body) private var stroke = LumenThreadPaint.line

        var body: some View {
            let shown = shown ?? scale
            let paint = LumenThreadPaint(
                ink: OverviewColors(palette: palette).ink, tint: Lumen.tint(palette), dark: scheme == .dark,
                plain: contrast == .increased, line: min(stroke, LumenReserveLook.weightLimit))
            GeometryReader { geometry in
                ZStack(alignment: .topLeading) {
                    thread(0...shown.age, in: geometry.size, paint: paint)
                    thread(shown.age...shown.low, in: geometry.size, paint: paint, isPlanned: true)
                    thread(shown.low...shown.high, in: geometry.size, paint: paint)
                    ForEach([shown.low, shown.median, shown.high].indices, id: \.self) { index in
                        let place = [shown.low, shown.median, shown.high][index]
                        tick(at: place, height: index == 1 ? 24 : 12, in: geometry.size, paint: paint)
                    }
                    if let free = shown.free {
                        tick(at: free, height: 12, in: geometry.size, paint: paint)
                        Image(systemName: "flag").font(.system(size: min(flag, 22))).foregroundStyle(paint.ink)
                            .frame(width: 24, height: 24)
                            .offset(x: along(free, in: geometry.size) - 12, y: level(geometry.size) - 32)
                            .transition(.opacity)
                    }
                    Circle().fill(paint.tint).frame(width: paint.headSide, height: paint.headSide)
                        .offset(
                            x: along(shown.age, in: geometry.size) - paint.headSide / 2,
                            y: level(geometry.size) - paint.headSide / 2)
                }
                .id(reduceMotion ? shown : nil).transition(.opacity)
            }
            .frame(height: 52)
            .environment(\.layoutDirection, .leftToRight)
            .scaleEffect(x: direction == .rightToLeft ? -1 : 1)
            .accessibilityHidden(true)
            .onChange(of: scale, initial: true) {
                guard self.shown != scale else { return }
                let motion =
                    reduceMotion
                    ? Motion.settle(Motion.reduced)
                    : Motion.settle(Motion.long).delay(Motion.seconds(Motion.medium))
                withAnimation(self.shown == nil ? nil : motion) { self.shown = scale }
            }
        }

        private func level(_ size: CGSize) -> CGFloat { size.height - 14 }

        private func along(_ place: Double, in size: CGSize) -> CGFloat { 12 + (size.width - 24) * place }

        private func thread(
            _ part: ClosedRange<Double>, in size: CGSize, paint: LumenThreadPaint, isPlanned: Bool = false
        ) -> some View {
            let start = along(part.lowerBound, in: size)
            return NativeLevelRule().stroke(
                paint.ink.opacity(isPlanned ? paint.dim : 1),
                style: .init(
                    lineWidth: paint.weight(), lineCap: .round, dash: isPlanned ? LumenThreadPaint.dash : [])
            )
            .frame(width: along(part.upperBound, in: size) - start, height: paint.weight())
            .offset(x: start, y: level(size) - paint.weight() / 2)
        }

        private func tick(at place: Double, height: CGFloat, in size: CGSize, paint: LumenThreadPaint) -> some View {
            Capsule().fill(paint.ink).frame(width: paint.weight(), height: height)
                .offset(x: along(place, in: size) - paint.weight() / 2, y: level(size) - height / 2)
        }
    }

    struct NativeLevelRule: Shape {
        func path(in rect: CGRect) -> Path {
            Path {
                $0.move(to: .init(x: rect.minX, y: rect.midY))
                $0.addLine(to: .init(x: rect.maxX, y: rect.midY))
            }
        }
    }
#endif
