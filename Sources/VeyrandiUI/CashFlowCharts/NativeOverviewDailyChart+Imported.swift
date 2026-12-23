#if os(iOS)
    import Charts
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    extension EnvironmentValues {
        @Entry var marksImportedHistory = false
    }

    struct NativeImportedHistoryMarks {
        let days: Set<FinancialDate>
        let runs: [[FinancialDate]]

        init(days: [NativeOverviewDay], marks: Bool, hidden: Bool) {
            let marked = days.filter { marks && !hidden && $0.holdsImported && $0.canSelect && $0.complete }
            self.days = Set(marked.map(\.date))
            var runs: [[FinancialDate]] = []
            var open = false
            for day in days {
                if self.days.contains(day.date) {
                    if open { runs[runs.count - 1].append(day.date) } else { runs.append([day.date]) }
                    open = true
                } else if !day.canSelect || !day.eventIDs.isEmpty {
                    open = false
                }
            }
            self.runs = runs
        }

        var labelled: [FinancialDate]? {
            runs.max { $0.count < $1.count }
        }
    }

    extension NativeOverviewDailyChart {
        func importedMarks(_ proxy: ChartProxy, marks: NativeImportedHistoryMarks) -> some View {
            GeometryReader { geometry in
                if let anchor = proxy.plotFrame {
                    let plot = geometry[anchor]
                    let outlined = snapshot.days.filter { marks.days.contains($0.date) && !shouldSplit($0) }
                    ForEach(outlined, id: \.date) { day in
                        if let slot = slot(day.date, proxy: proxy), let top = top(day, proxy: proxy),
                            let base = proxy.position(forY: 0.0)
                        {
                            let height = abs(base - top)
                            Capsule().strokeBorder(displayedDay == day.date ? tint : colors.ink, lineWidth: 1)
                                .frame(width: columnWidth(in: slot.width), height: height)
                                .position(x: plot.minX + slot.midX, y: plot.minY + (base + top) / 2)
                                .opacity(height < 1 ? 0 : displayedDay == nil || displayedDay == day.date ? 1 : 0.28)
                        }
                    }
                    if showAnnotations {
                        ForEach(marks.runs, id: \.first) { run in
                            if let first = run.first.flatMap({ slot($0, proxy: proxy) }),
                                let last = run.last.flatMap({ slot($0, proxy: proxy) })
                            {
                                bracket(width: last.maxX - first.minX - first.width * 0.38)
                                    .position(
                                        x: plot.minX + (first.midX + last.midX) / 2,
                                        y: plot.minY - annotationInset - 3)
                            }
                        }
                        if let run = marks.labelled, let first = run.first.flatMap({ slot($0, proxy: proxy) }),
                            let last = run.last.flatMap({ slot($0, proxy: proxy) })
                        {
                            let center = plot.minX + (first.midX + last.midX) / 2
                            let half = bracketLabelWidth / 2
                            Text.shell("chart.importedHistory").font(Font.allo(.footnote, weight: .medium))
                                .foregroundStyle(.primary).lineLimit(1).fixedSize()
                                .onGeometryChange(for: CGFloat.self, of: \.size.width) { bracketLabelWidth = $0 }
                                .position(
                                    x: min(max(center, half), max(half, geometry.size.width - half)),
                                    y: plot.minY - annotationInset - bracketHeight / 2 - 4)
                        }
                    }
                }
            }
            .environment(\.layoutDirection, .leftToRight)
            .allowsHitTesting(false).accessibilityHidden(true)
        }

        private func slot(_ day: FinancialDate, proxy: ChartProxy) -> CGRect? {
            guard let date = NativeFinancialDay.display(day), let start = proxy.position(forX: date),
                let next = Calendar.current.date(byAdding: .day, value: 1, to: date),
                let end = proxy.position(forX: next)
            else { return nil }
            return CGRect(x: start, y: 0, width: end - start, height: 0)
        }

        private func top(_ day: NativeOverviewDay, proxy: ChartProxy) -> CGFloat? {
            let factor = revealed == nil || revealed?.contains(day.date) == true ? 1.0 : 0.0
            return proxy.position(forY: min(OverviewPresentation.geometry(day.netSpending), upper) * factor)
        }

        private func bracket(width: CGFloat) -> some View {
            Path { path in
                path.move(to: .init(x: 0, y: 6))
                path.addLine(to: .init(x: 0, y: 0))
                path.addLine(to: .init(x: width, y: 0))
                path.addLine(to: .init(x: width, y: 6))
            }
            .stroke(Lumen.secondaryInk, lineWidth: 1)
            .frame(width: width, height: 6)
        }
    }
#endif
