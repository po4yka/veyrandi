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
            VStack(spacing: 12) {
                Text.shell("No records in \(name)")
                    .font(Font.allo(.body, weight: .medium))
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.bottom, 4)
                    .accessibilityAddTraits(.isHeader)
                Button(action: add) {
                    Label {
                        Text.shell("Add a record")
                    } icon: {
                        Image(systemName: "plus")
                    }
                    .font(Font.allo(.body, weight: .medium))
                }
                .buttonStyle(.glass)
                .buttonBorderShape(.capsule)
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

        private var name: String {
            NativeFinancialDay.display(state.entry)?
                .formatted(.dateTime.shown(in: locale).year().month(.abbreviated)) ?? ""
        }

        private func step(to nearest: NativeEmptyMonthState.Neighbor) -> some View {
            Button {
                open(nearest.month)
            } label: {
                Label {
                    Text(
                        verbatim: [
                            RootMonthRow.titles(in: locale)(nearest.month),
                            Localizer(locale: locale)("\(nearest.records) records"),
                        ].joined(separator: " · "))
                } icon: {
                    Image(systemName: nearest.earlier ? "arrow.backward" : "arrow.forward")
                }
            }
            .buttonStyle(.actionCapsule)
            .accessibilityIdentifier("native.transactions.empty.nearest")
        }
    }
#endif
