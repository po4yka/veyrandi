#if os(iOS)
    import SwiftUI

    /// The title mark of an entity page (the card use cases mockup): the sticker chip of the entity is the page
    /// title. It follows the fit rule of a sentence chip, so a long name shows the plain form and wraps. VoiceOver
    /// reads the name as the header of the page.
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
