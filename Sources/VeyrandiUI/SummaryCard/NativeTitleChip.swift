#if os(iOS)
    import SwiftUI

    struct NativeTitleChip: View {
        let chip: SummaryChip

        var body: some View {
            SummarySentence(chip: chip, size: .lead) { $0 }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text(verbatim: chip.name))
                .accessibilityAddTraits(.isHeader)
                .accessibilityIdentifier("native.title.chip")
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets(top: 8, leading: 4, bottom: 8, trailing: 4))
        }
    }
#endif
