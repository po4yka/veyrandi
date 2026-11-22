#if os(iOS)
    import SwiftUI

    /// Where a row sits in its list section. The veil of a section is one shape with one lit edge, and each row
    /// draws its part of that shape.
    enum LumenRowPlace: Hashable, Sendable {
        case only, first, middle, last

        init(index: Int, count: Int) {
            self =
                switch (index == 0, index == count - 1) {
                case (true, true): .only
                case (true, false): .first
                case (false, true): .last
                case (false, false): .middle
                }
        }

        var joinsAbove: Bool { self == .middle || self == .last }
        var joinsBelow: Bool { self == .middle || self == .first }
    }

    /// The part of a section veil behind one row (DESIGN.md section 9): the fill and the lit edge of a Lumen
    /// card. The shape is the rounded rectangle of the section; a part that joins a neighbor extends past the row,
    /// and the row clips it, so the edge runs around the section and not around each row. Reduce Transparency and
    /// Increase Contrast make the fill opaque; Increase Contrast draws the plain strong edge.
    private struct LumenRowSurface: View {
        let place: LumenRowPlace
        let radius: CGFloat
        @Environment(\.colorScheme) private var colorScheme
        @Environment(\.colorSchemeContrast) private var contrast
        @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

        /// The length that a joined part extends past the row; it is longer than the corner radius.
        private static let overlap: CGFloat = 48

        var body: some View {
            let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
            let light = colorScheme == .light
            ZStack {
                shape.fill(Lumen.surface(reduceTransparency: reduceTransparency))
                if contrast == .increased {
                    shape.strokeBorder(Color.primary.opacity(0.3), lineWidth: 1.5)
                } else {
                    // The edge is lit from the top of the section, as the edge of a card.
                    let top = Color.primary.opacity(place.joinsAbove ? 0.05 : (light ? 0.10 : 0.20))
                    shape.strokeBorder(
                        LinearGradient(
                            colors: [top, Color.primary.opacity(0.05)], startPoint: .top, endPoint: .bottom),
                        lineWidth: 1)
                }
            }
            .padding(.top, place.joinsAbove ? -Self.overlap : 0)
            .padding(.bottom, place.joinsBelow ? -Self.overlap : 0)
            .clipped()
        }
    }

    /// Puts each section of the content on one veil. `separate` gives each row its own veil in the shape of the
    /// system selection, for a list in a sidebar column.
    private struct LumenListRowsModifier: ViewModifier {
        var active: Bool
        var separate: Bool

        func body(content: Content) -> some View {
            if !active {
                content
            } else if separate {
                content.lumenListRow(.only, separate: true)
            } else {
                ForEach(sections: content) { section in
                    Section {
                        let rows = section.content
                        ForEach(Array(rows.enumerated()), id: \.element.id) { index, row in
                            row.lumenListRow(.init(index: index, count: rows.count))
                        }
                    } header: {
                        section.header
                    } footer: {
                        section.footer
                    }
                }
            }
        }
    }

    /// A row with swipe actions on its part of the section veil. While the actions of an edge show, the row has its
    /// own rounded veil, as the system row has. The system reports that state from iOS 27; an earlier system keeps
    /// the part of the section shape, with a square end, while the row is open.
    private struct LumenSwipeRowModifier<Leading: View, Trailing: View>: ViewModifier {
        let place: LumenRowPlace?
        let separate: Bool
        let leading: Leading
        let trailing: Trailing
        @State private var leadingShown = false
        @State private var trailingShown = false

        func body(content: Content) -> some View {
            let row = content.lumenListRow(place, separate: separate || leadingShown || trailingShown)
            if #available(iOS 27, *) {
                row
                    .swipeActions(edge: .trailing) {
                        trailing
                    } onPresentationChanged: {
                        trailingShown = $0
                    }
                    .swipeActions(edge: .leading) {
                        leading
                    } onPresentationChanged: {
                        leadingShown = $0
                    }
            } else {
                row.swipeActions(edge: .trailing) { trailing }.swipeActions(edge: .leading) { leading }
            }
        }
    }

    extension View {
        /// Puts one row with swipe actions on its part of the section veil; see `lumenListRow`.
        func lumenSwipeRow(
            _ place: LumenRowPlace?, separate: Bool = false, @ViewBuilder leading: () -> some View,
            @ViewBuilder trailing: () -> some View
        ) -> some View {
            modifier(
                LumenSwipeRowModifier(place: place, separate: separate, leading: leading(), trailing: trailing()))
        }

        /// Puts the sections of a list on the Lumen veil, one veil with a lit edge for each section. The modifier
        /// reads each row of the content, so a long list of records gives each row its place with `lumenListRow`.
        func lumenListRows(_ active: Bool = true, separate: Bool = false) -> some View {
            modifier(LumenListRowsModifier(active: active, separate: separate))
        }

        /// Puts one row on its part of the section veil. A nil place keeps the system row background. `separate`
        /// gives the row its own veil, as `lumenListRows` does.
        func lumenListRow(_ place: LumenRowPlace?, separate: Bool = false) -> some View {
            listRowBackground(
                place.map {
                    LumenRowSurface(
                        place: separate ? .only : $0, radius: separate ? Lumen.rowRadius : Lumen.cardRadius)
                })
        }

        /// Puts the rows on the open page, with no surface and no separator: a block with one figure
        /// (DESIGN.md section 9).
        func lumenOpenRows() -> some View {
            listRowBackground(Color.clear).listRowSeparator(.hidden)
        }
    }
#endif
