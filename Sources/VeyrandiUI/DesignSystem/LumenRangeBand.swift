#if os(iOS)
    import SwiftUI
    import VeyrandiPresentation

    struct LumenRangeBand: View {
        let low: Int
        let mark: Int
        let high: Int
        @ScaledMetric(relativeTo: .caption) private var labelHeight: CGFloat = 16

        var body: some View {
            GeometryReader { proxy in
                let scale = proxy.size.width / CGFloat(max(high + max(high / 5, 1), 1))
                ZStack(alignment: .topLeading) {
                    Capsule().fill(Color.lumenNeutralFill)
                        .frame(width: proxy.size.width, height: 6).offset(y: 4)
                    Capsule().fill(Color.primary.opacity(0.55))
                        .frame(width: max(CGFloat(high - low) * scale, 6), height: 6)
                        .offset(x: CGFloat(low) * scale, y: 4)
                    Capsule().fill(Color.primary)
                        .frame(width: 3, height: 14).offset(x: CGFloat(mark) * scale - 1.5)
                    ForEach(Array(Set([low, mark, high])).sorted(), id: \.self) { value in
                        Text(verbatim: String(value)).font(Font.allo(.footnote)).monospacedDigit()
                            .foregroundStyle(Lumen.secondaryInk).fixedSize()
                            .position(x: CGFloat(value) * scale, y: 16 + labelHeight / 2)
                    }
                }
            }
            .frame(height: 16 + labelHeight)
            .accessibilityHidden(true)
        }
    }
#endif
