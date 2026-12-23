#if os(iOS)
    import Charts
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeOverviewChartHover: View {
        let proxy: ChartProxy
        let snapshot: NativeOverviewSnapshot
        @Binding var preview: FinancialDate?
        @Environment(\.amountsHidden) private var hidden
        var body: some View {
            GeometryReader { geometry in
                Color.clear.onContinuousHover { phase in
                    guard !hidden else { preview = nil; return }
                    switch phase {
                    case .ended: preview = nil
                    case let .active(location):
                        guard let anchor = proxy.plotFrame else { preview = nil; return }
                        let frame = geometry[anchor]
                        guard frame.contains(location),
                            let date = proxy.value(atX: location.x - frame.minX, as: Date.self),
                            let day = NativeFinancialDay.from(date),
                            snapshot.days.contains(where: { $0.date == day && $0.canSelect })
                        else {
                            preview = nil; return
                        }
                        preview = day
                    }
                }
            }
            .environment(\.layoutDirection, .leftToRight)
        }
    }
#endif
