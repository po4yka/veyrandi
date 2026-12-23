#if os(iOS) && DEBUG
    import SwiftUI
    import VeyrandiPresentation

    struct LumenLabPromisedPage: View {
        enum Form: String, CaseIterable {
            case lanes, bundle
        }

        fileprivate struct Item: Sendable {
            let name: String
            let note: String
            let promise: LumenLabPromise
        }

        private static let items = [
            Item(name: "Rent", note: "", promise: .init(days: 6, term: .open)),
            Item(name: "Car loan", note: "until Aug", promise: .init(days: 1.5, term: .until(month: 8))),
            Item(name: "Subscriptions", note: "", promise: .init(days: 0.4, term: .open)),
            Item(name: "Car insurance", note: "in May", promise: .init(days: 2, term: .once(month: 5))),
            Item(name: "Phone", note: "until Mar", promise: .init(days: 0.5, term: .until(month: 3))),
        ]
        private static let names = [
            "Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec",
        ]

        @State private var form = LumenLabChoice<Form>.launched(0, or: .lanes)
        @State private var released: Int? = LumenLabPromisedPage.launched("r")
        @State private var month: Int? = LumenLabPromisedPage.launched("m")

        private static func launched(_ mark: Character) -> Int? {
            LumenLabLaunch.state.split(separator: ".").last { $0.first == mark }.flatMap { Int($0.dropFirst()) }
        }

        @ScaledMetric(relativeTo: .body) private var scale: CGFloat = 1

        private var kept: [LumenLabPromise] {
            Self.items.indices.filter { $0 != released }.map { Self.items[$0].promise }
        }

        var body: some View {
            VStack(alignment: .leading, spacing: Lumen.cardGap) {
                LumenLabChoice(title: "form", selection: $form)
                VStack(alignment: .leading, spacing: 18) {
                    readout
                    switch form {
                    case .lanes: lanes
                    case .bundle: bundle
                    }
                }
                .lumenCard()
            }
            .onChange(of: form) { month = nil }
        }

        private var readout: some View {
            if let month {
                let load = LumenLabPromise.load(kept, month: month + 1)
                return LumenLabReadout(
                    label: "\(Self.names[month]) 2027", figure: LumenLabDays.text(load), unit: "work days",
                    detail: LumenLabDays.money(load))
            }
            let total = kept.map(\.total).reduce(0, +)
            let label = "Next 12 months"
            guard let released else {
                return LumenLabReadout(
                    label: label, figure: LumenLabDays.text(total), unit: "work days are promised",
                    detail: LumenLabDays.money(total))
            }
            let item = Self.items[released]
            return LumenLabReadout(
                label: label, figure: LumenLabDays.text(total), unit: "work days are promised",
                detail: "Without \(item.name): \(LumenLabDays.text(item.promise.total)) work days fewer")
        }

        private var lanes: some View {
            VStack(alignment: .leading, spacing: 6) {
                ForEach(Self.items.indices, id: \.self) { index in
                    row(index) {
                        LumenLabMark(
                            model: LumenLabPromiseMark(
                                items: [Self.items[index].promise], released: released == index ? 0 : nil,
                                scale: scale),
                            height: LumenLabPromiseMark.height([Self.items[index].promise], scale: scale)
                        ) { $0.draw(in: $1, &$2, $3) }
                    }
                }
                axis.padding(.top, 8)
            }
        }

        private var bundle: some View {
            let order = Self.items.indices.sorted {
                (Self.items[$0].promise.end ?? .max, $0) < (Self.items[$1].promise.end ?? .max, $1)
            }
            let promises = order.map { Self.items[$0].promise }
            return VStack(alignment: .leading, spacing: 6) {
                LumenLabMark(
                    model: LumenLabPromiseMark(
                        items: promises, released: released.flatMap { order.firstIndex(of: $0) }, scale: scale,
                        month: month),
                    height: LumenLabPromiseMark.height(promises, scale: scale)
                ) { $0.draw(in: $1, &$2, $3) }
                .lumenLabScrub(count: LumenLabPromise.months, selection: $month)
                axis
                VStack(spacing: 0) { ForEach(order, id: \.self) { row($0) { EmptyView() } } }.padding(.top, 8)
            }
        }

        private func row(_ index: Int, @ViewBuilder below: () -> some View) -> some View {
            let item = Self.items[index]
            return LumenLabThreadRow(
                name: item.name, note: item.note, value: LumenLabDays.text(item.promise.total),
                dim: released == index, selected: false
            ) {
                month = nil
                released = released == index ? nil : index
            } below: {
                below()
            }
            .accessibilityLabel(
                Text(verbatim: "\(item.name) \(item.note), \(LumenLabDays.text(item.promise.total)) work days")
            )
            .accessibilityValue(Text(verbatim: released == index ? "Not counted" : ""))
        }

        private var axis: some View {
            LumenLabAxis(
                labels: ["Today", "Mar", "Jun", "Sep", "Dec"].enumerated().map {
                    LumenLabAxisLabel(place: Double($0.offset) / 4, text: $0.element)
                })
        }
    }

    struct LumenLabPromiseMark: Sendable {
        static let pitch: CGFloat = 4.4
        static let gap: CGFloat = 5
        static let edge: CGFloat = 5

        let items: [LumenLabPromise]
        let released: Int?
        let scale: CGFloat
        var month: Int?

        static func height(_ items: [LumenLabPromise], scale: CGFloat) -> CGFloat {
            let threads = items.map(\.threads).reduce(0, +)
            return scale
                * (edge * 2 + CGFloat(threads - items.count) * pitch + CGFloat(items.count - 1) * (pitch + gap))
        }

        func draw(in frame: LumenLabFrame, _ context: inout GraphicsContext, _ size: CGSize) {
            let (edge, pitch, gap) = (Self.edge * scale, Self.pitch * scale, Self.gap * scale)
            let lead = frame.weight / 2
            let width = size.width - frame.weight * 2
            let step = width / CGFloat(LumenLabPromise.months)
            if let month {
                let column = CGRect(x: CGFloat(month) * step, y: 0, width: step, height: size.height)
                context.fill(Path(roundedRect: column, cornerRadius: 6), with: .color(frame.ink.opacity(0.1)))
            }
            var level = edge
            for (index, item) in items.enumerated() {
                let far = CGFloat(item.end ?? LumenLabPromise.months) * step
                let near = if case .once = item.term { far - step } else { lead }
                let top = level
                for thread in 0..<item.threads {
                    let part = min(item.days - Double(thread), 1)
                    let whole = (frame.plain ? 1 : 0.75) * (0.45 + 0.55 * part)
                    var path = Path()
                    path.move(to: CGPoint(x: near, y: level))
                    path.addLine(to: CGPoint(x: far, y: level))
                    stroke(path, fades: item.end == nil, released == index ? 0.2 : whole, frame, in: &context)
                    if thread < item.threads - 1 { level += pitch }
                }
                if item.end != nil {
                    let side = frame.weight * 4
                    let knot = CGRect(x: far - side / 2, y: top - side / 2, width: side, height: level - top + side)
                    context.fill(
                        Path(roundedRect: knot, cornerRadius: side / 2),
                        with: .color(released == index ? frame.ink.opacity(0.35) : frame.tint))
                }
                level += pitch + gap
            }
        }

        private func stroke(
            _ path: Path, fades: Bool, _ strength: Double, _ frame: LumenLabFrame, in context: inout GraphicsContext
        ) {
            let far = path.boundingRect.maxX
            let light = Gradient(stops: [
                .init(color: frame.ink.opacity(strength), location: 0.86),
                .init(color: frame.ink.opacity(fades ? 0 : strength), location: 1),
            ])
            context.stroke(
                path, with: .linearGradient(light, startPoint: .zero, endPoint: CGPoint(x: far, y: 0)),
                style: StrokeStyle(lineWidth: frame.weight, lineCap: .round))
        }
    }
#endif
