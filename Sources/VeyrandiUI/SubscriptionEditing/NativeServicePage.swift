#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeServiceBrandLabel: View {
        let brand: NativeServiceBrand
        @ScaledMetric(relativeTo: .body) private var scale: CGFloat = 1

        var body: some View {
            Label {
                VStack(alignment: .leading) {
                    Text(verbatim: brand.name)
                    Text.shell(brand.kind.label).font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
                }
            } icon: {
                NativeServiceGlyph(service: brand, size: 24 * min(scale, 1.4), isGlass: true)
                    .foregroundStyle(Color.primary)
            }
        }
    }

    struct NativeServicePage: View {
        let selected: String?
        let onChoose: (NativeServiceBrand?) -> Void
        @Environment(\.dismiss) private var dismiss
        @Environment(\.locale) private var locale
        @State private var query = ""

        var body: some View {
            LumenList {
                if query.isEmpty { row(nil) }
                ForEach(brands) { row($0) }
            }
            .searchable(text: $query, prompt: Text.shell("Search services"))
            .navigationTitle(Text.shell("Service"))
        }

        private var brands: [NativeServiceBrand] {
            guard query.isEmpty else { return NativeServiceCatalog.search(query) }
            let common = NativeServiceCatalog.common(in: locale.region)
            let current = selected.flatMap(NativeServiceCatalog.brand)
            return (current.map { [$0] } ?? []) + common.filter { $0 != current }
        }

        private func row(_ brand: NativeServiceBrand?) -> some View {
            Button {
                onChoose(brand)
                dismiss()
            } label: {
                LabeledContent {
                    if selected == brand?.id { Image(systemName: "checkmark") }
                } label: {
                    if let brand { NativeServiceBrandLabel(brand: brand) } else { Text.shell("None") }
                }
            }
            .accessibilityAddTraits(selected == brand?.id ? .isSelected : [])
            .accessibilityIdentifier("native.subscription.brand.\(brand?.id ?? "none")")
        }
    }
#endif
