import SwiftUI
import VeyrandiApplication
import VeyrandiPresentation

struct MacReceiptCrop: View {
    let image: CGImage
    @Binding var crop: NativeCaptureCrop

    var body: some View {
        HStack(spacing: 20) {
            Image(decorative: image, scale: 1)
                .resizable().scaledToFit()
                .accessibilityLabel("Receipt")
                .overlay {
                    GeometryReader { proxy in
                        Rectangle().strokeBorder(.tint, lineWidth: 2)
                            .frame(width: proxy.size.width * crop.width, height: proxy.size.height * crop.height)
                            .offset(x: proxy.size.width * crop.left, y: proxy.size.height * crop.top)
                    }
                }
                .environment(\.layoutDirection, .leftToRight)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            VStack(alignment: .leading, spacing: 12) {
                Text("Receipt area").font(Font.allo(.body, weight: .medium))
                edge("Left edge", value: crop.left, other: 1 - crop.width - crop.left) {
                    NativeCaptureCrop(area: $0, top: crop.top, width: crop.width + crop.left - $0, height: crop.height)
                }
                edge("Right edge", value: 1 - crop.left - crop.width, other: crop.left) {
                    NativeCaptureCrop(area: crop.left, top: crop.top, width: 1 - crop.left - $0, height: crop.height)
                }
                edge("Top edge", value: crop.top, other: 1 - crop.height - crop.top) {
                    NativeCaptureCrop(area: crop.left, top: $0, width: crop.width, height: crop.height + crop.top - $0)
                }
                edge("Bottom edge", value: 1 - crop.top - crop.height, other: crop.top) {
                    NativeCaptureCrop(area: crop.left, top: crop.top, width: crop.width, height: 1 - crop.top - $0)
                }
                Button("Full image") { crop = .full }
            }.frame(width: 220)
        }
    }

    private func edge(
        _ title: LocalizedStringKey, value: Double, other: Double,
        change: @escaping (Double) -> NativeCaptureCrop?
    ) -> some View {
        let range = 0...max(0.01, 0.94 - other)
        return Slider(
            value: Binding(
                get: { min(max(0, value), range.upperBound) },
                set: { if let next = change($0) { crop = next } }),
            in: range, step: 0.01
        ) { Text(title) }.accessibilityValue(Text(value, format: .percent.precision(.fractionLength(0))))
    }
}
