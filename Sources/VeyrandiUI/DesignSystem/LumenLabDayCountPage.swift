#if DEBUG
    #if os(iOS)
        import SwiftUI
        import VeyrandiPresentation

        struct LumenLabDayCountSample: Sendable {
            var days = "14,610"
            var low = 30
            var median = 40
            var high = 50
            var calculated = "1 Jul 2026"

            var figure: String { "≈\u{00A0}\(days)" }
            var range: String { "Range \(low) to \(high) years, calculated \(calculated)" }
            var spoken: String { "Life time. About \(days) days. \(range)" }
        }

        struct LumenLabDayCountPage: View {
            private let sample = LumenLabDayCountSample()

            var body: some View {
                VStack(alignment: .leading, spacing: Lumen.cardGap) {
                    lead
                    tiles
                    LumenLabDayCountSpan(sample: sample)
                    accounts
                }
            }

            private var lead: some View {
                VStack(alignment: .leading, spacing: 8) {
                    Text(verbatim: "+€1,240.00").font(VeyrandiTypography.font(.hero))
                    Text(
                        verbatim:
                            "You earned €3,100.00 and spent €1,860.00. The largest share went to Housing: €752.50."
                    )
                    .font(VeyrandiTypography.font(.summaryCard)).foregroundStyle(Lumen.secondaryInk)
                    .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .lumenCard()
                .accessibilityHidden(true)
            }

            private var tiles: some View {
                Grid(horizontalSpacing: Lumen.cardGap, verticalSpacing: Lumen.cardGap) {
                    GridRow {
                        stubTile("Week", "€182.40", "24 to 30 Nov")
                        stubTile("Net worth", "+€412.00", "Change in Nov 2026")
                    }
                }
            }

            private func stubTile(_ title: String, _ figure: String, _ caption: String) -> some View {
                VStack(alignment: .leading, spacing: 8) {
                    Text(verbatim: title).font(Font.allo(.body, weight: .medium)).frame(minHeight: 44)
                    Text(verbatim: caption).font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
                    Text(verbatim: figure).font(VeyrandiTypography.font(.summaryCard)).monospacedDigit()
                    Spacer(minLength: 4)
                }
                .frame(maxWidth: .infinity, minHeight: 132, alignment: .topLeading)
                .lumenCard(padding: 16)
                .accessibilityHidden(true)
            }

            private var accounts: some View {
                VStack(alignment: .leading, spacing: 12) {
                    Text(verbatim: "Accounts").font(Font.allo(.body, weight: .medium)).frame(minHeight: 44)
                    ForEach(["Main card", "Savings"], id: \.self) { name in
                        HStack {
                            Text(verbatim: name)
                            Spacer()
                            Text(verbatim: name == "Savings" ? "€8,300.00" : "€1,912.35").monospacedDigit()
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .lumenCard()
                .accessibilityHidden(true)
            }
        }

        struct LumenLabDayCountSpan: View {
            let sample: LumenLabDayCountSample

            var body: some View {
                Button {
                } label: {
                    VStack(alignment: .leading, spacing: 10) {
                        Text(verbatim: "Life time").font(Font.allo(.body, weight: .medium)).frame(minHeight: 44)
                        HStack(alignment: .firstTextBaseline) {
                            Text(verbatim: "\(sample.low) to \(sample.high) years")
                                .font(VeyrandiTypography.font(.summaryCard)).monospacedDigit()
                            Spacer()
                            Text(verbatim: "\(sample.figure) days").font(Font.allo(.body)).monospacedDigit()
                                .foregroundStyle(Lumen.secondaryInk)
                        }
                        LumenLabDayCountBand(low: sample.low, median: sample.median, high: sample.high)
                            .frame(height: 28)
                        Text(verbatim: "Group range, calculated \(sample.calculated)").font(Font.allo(.footnote))
                            .foregroundStyle(Lumen.secondaryInk)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .lumenCard()
                .accessibilityElement(children: .ignore)
                .accessibilityAddTraits(.isButton)
                .accessibilityLabel(Text(verbatim: sample.spoken))
                .accessibilityIdentifier("lumenLab.dayCount.span")
            }
        }

        struct LumenLabDayCountBand: View {
            let low: Int
            let median: Int
            let high: Int

            var body: some View {
                GeometryReader { proxy in
                    let scale = proxy.size.width / CGFloat(max(high + 10, 1))
                    ZStack(alignment: .topLeading) {
                        Capsule().fill(Lumen.secondaryInk.opacity(0.18))
                            .frame(width: proxy.size.width, height: 6).offset(y: 4)
                        Capsule().fill(Color.primary.opacity(0.55))
                            .frame(width: CGFloat(high - low) * scale, height: 6)
                            .offset(x: CGFloat(low) * scale, y: 4)
                        Capsule().fill(Color.primary)
                            .frame(width: 3, height: 14).offset(x: CGFloat(median) * scale - 1.5)
                        ForEach([low, median, high], id: \.self) { year in
                            Text(verbatim: String(year)).font(Font.allo(.footnote)).monospacedDigit()
                                .foregroundStyle(Lumen.secondaryInk)
                                .position(x: CGFloat(year) * scale, y: 22)
                        }
                    }
                }
                .accessibilityHidden(true)
            }
        }
    #endif
#endif
