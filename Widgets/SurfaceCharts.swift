import Foundation
import SwiftUI
import VeyrandiApplication
import VeyrandiCore
import WidgetKit

extension SystemSurfaceAmount {
    /// The value as a chart coordinate. Charts only; text always uses the exact amount.
    var plotted: Double { NSDecimalNumber(decimal: money.amount.decimalValue).doubleValue }
}

enum SurfaceSum {
    /// The exact sum of amounts in one currency, or nil when one is missing or the currencies differ.
    static func total(_ amounts: [SystemSurfaceAmount?]) -> SystemSurfaceAmount? {
        guard let first = amounts.first ?? nil else { return nil }
        var money = first.money
        var isEstimated = first.isEstimated
        for amount in amounts.dropFirst() {
            guard let amount, let sum = try? money.adding(amount.money) else { return nil }
            money = sum
            isEstimated = isEstimated || amount.isEstimated
        }
        return SystemSurfaceAmount(money, isEstimated: isEstimated)
    }
}

/// Weekly expense columns on tracks, with an income marker per week and the current week on a neutral band.
/// A week without a value keeps its empty track.
struct SurfaceWeekColumns: View {
    let weeks: [SystemSurfaceCashFlow.Week]
    let text: SystemSurfaceText
    let showsLabels: Bool

    private var largest: Double { max(weeks.compactMap { $0.expense?.plotted }.max() ?? 0, 1) }

    @Environment(\.surfacePalette) private var palette

    var body: some View {
        HStack(alignment: .bottom, spacing: 6) {
            ForEach(Array(weeks.enumerated()), id: \.offset) { _, week in
                VStack(spacing: 3) {
                    column(week)
                    if showsLabels {
                        Text(verbatim: text("\(week.dates.start.day)–\(week.dates.end.day)"))
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                    }
                }
                .frame(maxWidth: .infinity)
            }
        }
    }

    private func column(_ week: SystemSurfaceCashFlow.Week) -> some View {
        Capsule()
            .fill(.quaternary)
            .frame(width: 10)
            .overlay(alignment: .bottom) {
                GeometryReader { proxy in
                    if let value = week.expense?.plotted, value > 0 {
                        Capsule()
                            .fill(SystemSurfaceColor.chartInk(palette))
                            .frame(height: max(proxy.size.height * value / largest, 10))
                            .frame(maxHeight: .infinity, alignment: .bottom)
                            .widgetAccentable()
                    }
                }
            }
            .overlay(alignment: .top) {
                if week.hasIncome {
                    Circle().fill(SystemSurfaceColor.positive).frame(width: 6, height: 6).offset(y: -9)
                }
            }
            .padding(.top, 10)
            .padding(.horizontal, 4)
            .background {
                if week.isCurrent { RoundedRectangle(cornerRadius: 6).fill(.quaternary.opacity(0.5)) }
            }
    }
}

/// The share strip of the largest categories. The last part, Other, uses the neutral fill. No values draws the track.
struct SurfaceShareStrip: View {
    let values: [Double]

    private var total: Double { max(values.reduce(0, +), 1) }

    var body: some View {
        GeometryReader { proxy in
            HStack(spacing: 2) {
                ForEach(Array(values.enumerated()), id: \.offset) { index, value in
                    Capsule()
                        .fill(index == values.count - 1 && values.count > 3 ? .tertiary : .primary)
                        .opacity(index < 3 ? 1 - Double(index) * 0.25 : 1)
                        .frame(width: max((proxy.size.width - CGFloat(values.count) * 2) * value / total, 2))
                }
            }
            .widgetAccentable()
        }
        .frame(height: 6)
        .background(Capsule().fill(.quaternary))
    }
}

/// A line of plotted values on a fixed domain, with an end dot and a light fill. No axis, rule, or label.
struct SurfaceLine: Shape {
    let values: [Double]
    /// The number of points on the full x domain, so a partial series ends at today.
    let slots: Int
    let ceiling: Double
    let floor: Double
    var closed = false

    func path(in rect: CGRect) -> Path {
        var path = Path()
        let points = Self.points(values, slots: slots, ceiling: ceiling, floor: floor, in: rect)
        guard let first = points.first, let last = points.last else { return path }
        path.move(to: first)
        for point in points.dropFirst() { path.addLine(to: point) }
        if closed {
            path.addLine(to: CGPoint(x: last.x, y: rect.maxY))
            path.addLine(to: CGPoint(x: first.x, y: rect.maxY))
            path.closeSubpath()
        }
        return path
    }

    static func points(_ values: [Double], slots: Int, ceiling: Double, floor: Double, in rect: CGRect) -> [CGPoint] {
        let span = max(ceiling - floor, 1)
        let step = slots > 1 ? rect.width / CGFloat(slots - 1) : 0
        return values.enumerated().map { index, value in
            CGPoint(x: rect.minX + CGFloat(index) * step, y: rect.maxY - rect.height * CGFloat((value - floor) / span))
        }
    }
}
