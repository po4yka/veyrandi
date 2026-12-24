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
                    .background(alignment: .top) { if showsThreads && !waiting { threads } }
                    .padding(.top, LumenDayLinePaint.level - LumenDayLinePaint.bare / 2)
                    .padding(.bottom, showsThreads ? NativeMonthThreads.drop : 0)
                message
                    .multilineTextAlignment(.center)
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
            .animation(Motion.settle(reduceMotion ? Motion.reduced : Motion.fast), value: state.month)
        }

        private var message: some View {
            VStack(spacing: 8) {
                headline
                    .font(Font.allo(.body, weight: .medium))
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.bottom, 8)
                    .accessibilityAddTraits(.isHeader)
                NativeAddRecordButton(add: add)
                    .padding(.bottom, 4)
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

        private var headline: Text {
            state.newBook
                ? Text.shell("No records yet")
                : Text.shell("No records in \(title(NativeFinancialDay.display(state.entry)))")
        }

        private func title(_ date: Date?) -> String {
            date?.formatted(.dateTime.shown(in: locale).year().month(.abbreviated)) ?? ""
        }

        private func step(to nearest: NativeEmptyMonthState.Neighbor) -> some View {
            Button {
                open(nearest.month)
            } label: {
                Text(
                    verbatim: [
                        title(nearest.month.displayDate(in: .current)),
                        Localizer(locale: locale)("\(nearest.records) records"),
                    ].joined(separator: textSize.isAccessibilitySize ? "\n" : " · "))
            }
            .buttonStyle(.actionCapsule)
            .accessibilityIdentifier("native.transactions.empty.nearest")
        }
    }

    struct NativeAddRecordButton: View {
        let add: () -> Void
        @Environment(\.dynamicTypeSize) private var textSize

        var body: some View {
            Button(action: add) {
                Group {
                    if textSize.isAccessibilitySize {
                        Text.shell("Add a record").fixedSize(horizontal: false, vertical: true)
                    } else {
                        Label {
                            Text.shell("Add a record")
                        } icon: {
                            Image(systemName: "plus")
                        }
                    }
                }
                .font(Font.allo(.body, weight: .medium))
            }
            .buttonStyle(.glass)
            .buttonBorderShape(.capsule)
            .controlSize(.large)
            .nativeWriteControl()
        }
    }
#endif
