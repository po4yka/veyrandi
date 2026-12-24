#if os(iOS)
    import SwiftUI
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeCategoryIdentityPickers: View {
        @Binding var icon: CategoryIcon
        @Binding var color: CategoryColor?

        var body: some View {
            Picker(selection: $icon) {
                ForEach(CategoryIcon.allCases, id: \.self) { icon in
                    Label {
                        Text.shell(icon.nativeTitle)
                    } icon: {
                        Image(icon.rawValue, bundle: .presentation)
                    }
                    .tag(icon)
                }
            } label: {
                Text.shell("Icon")
            }
            .pickerStyle(.navigationLink)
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
