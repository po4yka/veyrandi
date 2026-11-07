#if os(iOS)
    import SwiftUI
    import VeyrandiCore

    /// The icon and the color of a category in its editor. The color list shows each color of the category color set
    /// (DESIGN.md section 9) with its swatch; `nil` lasts only until the editor reads the catalog.
    struct NativeCategoryIdentityPickers: View {
        @Binding var icon: CategoryIcon
        @Binding var color: CategoryColor?

        var body: some View {
            Picker(selection: $icon) {
                ForEach(CategoryIcon.allCases, id: \.self) { icon in
                    Label {
                        Text.shell(icon.nativeTitle)
                    } icon: {
                        Image(icon.rawValue, bundle: .module)
                    }
                    .tag(icon)
                }
            } label: {
                Text.shell("Icon")
            }
            .accessibilityIdentifier("native.catalog.icon")
            Picker(selection: $color) {
                ForEach(CategoryColor.allCases, id: \.self) { color in
                    Label {
                        Text.shell(color.nativeTitle)
                    } icon: {
                        Image(systemName: "circle.fill").foregroundStyle(OverviewColors.category(color))
                    }
                    .tag(Optional(color))
                }
            } label: {
                Text.shell("Color")
            }
            .pickerStyle(.navigationLink)
            .accessibilityIdentifier("native.catalog.color")
        }
    }
#endif
