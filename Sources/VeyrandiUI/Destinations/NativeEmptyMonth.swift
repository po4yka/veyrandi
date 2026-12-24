#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeEmptyMonth: View {
        let state: NativeEmptyMonthState
        let waiting: Bool
        let add: () -> Void
        let importFile: () -> Void
        let open: (NativeStoryMonth) -> Void
        @Environment(\.locale) private var locale
        @Environment(\.dynamicTypeSize) private var textSize
        @Environment(\.verticalSizeClass) private var heightClass
        @Environment(\.accessibilityReduceMotion) private var reduceMotion

        var body: some View {
            VStack(spacing: 0) {
                LumenDayLineMark(line: state.line)
                    .allowsHitTesting(false)
                    .accessibilityElement()
                    .accessibilityLabel(Text.shell("Days of the period"))
                    .accessibilityValue(Text(verbatim: Localizer(locale: locale)("\(0) days with records")))
                    .accessibilityIdentifier("native.transactions.dayLine")
                    .accessibilityHidden(waiting)
                    .background(alignment: .top) { if showsThreads { threads } }
                    .padding(.bottom, showsThreads ? NativeMonthThreads.drop : 0)
                message
                    .padding(.top, 12)
                    .opacity(waiting ? 0 : 1)
                    .disabled(waiting)
                    .accessibilityHidden(waiting)
            }
            .frame(maxWidth: .infinity)
        }

        private var showsThreads: Bool { !textSize.isAccessibilitySize && heightClass != .compact }

        private var threads: some View {
            NativeMonthThreadsMark(
                days: state.line.count, reach: Double(state.line.reached), entry: state.entryPlace
            )
            .id(reduceMotion ? state.month : nil)
            .transition(.opacity)
            .frame(height: LumenDayLinePaint.bare + NativeMonthThreads.drop)
            .animation(Motion.settle(reduceMotion ? Motion.reduced : Motion.short), value: state.month)
        }

        private var message: some View {
            VStack(spacing: 8) {
                Text.shell("No records in \(title(NativeFinancialDay.display(state.entry)))")
                    .font(Font.allo(.body, weight: .medium))
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.bottom, 8)
                    .accessibilityAddTraits(.isHeader)
                Button(action: add) {
                    caption(Text.shell("Add a record"), symbol: "plus")
                        .font(Font.allo(.body, weight: .medium))
                }
                .buttonStyle(.glass)
                .buttonBorderShape(.capsule)
                .controlSize(.large)
                .padding(.bottom, 4)
                .nativeWriteControl()
                .accessibilityIdentifier("native.transactions.empty.add")
                if let nearest = state.nearest { step(to: nearest) }
                if !state.future {
                    Button(action: importFile) { Text.shell("Import a bank file") }
                        .buttonStyle(.actionCapsule)
                        .nativeWriteControl()
                        .accessibilityIdentifier("native.transactions.empty.import")
                }
            }
        }

        private func title(_ date: Date?) -> String {
            date?.formatted(.dateTime.shown(in: locale).year().month(.abbreviated)) ?? ""
        }

        @ViewBuilder private func caption(_ title: Text, symbol: String) -> some View {
            if textSize.isAccessibilitySize {
                title.multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
            } else {
                Label {
                    title
                } icon: {
                    Image(systemName: symbol)
                }
            }
        }

        private func step(to nearest: NativeEmptyMonthState.Neighbor) -> some View {
            Button {
                open(nearest.month)
            } label: {
                caption(
                    Text(
                        verbatim: [
                            title(nearest.month.displayDate(in: .current)),
                            Localizer(locale: locale)("\(nearest.records) records"),
                        ].joined(separator: textSize.isAccessibilitySize ? "\n" : " · ")),
                    symbol: nearest.earlier ? "arrow.backward" : "arrow.forward")
            }
            .buttonStyle(.actionCapsule)
            .accessibilityIdentifier("native.transactions.empty.nearest")
        }
    }
#endif
