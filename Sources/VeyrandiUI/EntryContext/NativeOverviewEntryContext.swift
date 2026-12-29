#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiPresentation

    struct NativeOverviewEntryContext: View {
        let entry: NativeEntrySession
        @Environment(\.nativeOverviewContentSession) private var overview
        @Environment(\.amountsHidden) private var hidden
        @ViewBuilder var body: some View {
            if let tripID = entry.draft?.overviewTripID {
                Section {
                    HStack {
                        Label {
                            if hidden {
                                Text.shell("Trip or event")
                            } else if let trip = overview?.value?.trips.first(where: { $0.id == tripID }) {
                                Text(verbatim: trip.definition.name)
                            } else {
                                Text.shell("This trip or event is no longer available.")
                            }
                        } icon: {
                            Image("luggage", bundle: SummaryChip.glyphBundle).accessibilityHidden(true)
                        }
                        Spacer()
                        Button {
                            entry.updateInput { $0.overviewTripID = nil }
                            overview?.clearPendingEntry()
                        } label: {
                            Label {
                                Text.shell("Remove context")
                            } icon: {
                                Image(systemName: "xmark.circle.fill")
                            }
                        }
                        .disabled(entry.draft?.prepared != nil).labelStyle(.iconOnly)
                        .accessibilityIdentifier("native.entry.context.remove")
                    }
                }
                .accessibilityIdentifier("native.entry.context")
            }
        }

    }
#endif
