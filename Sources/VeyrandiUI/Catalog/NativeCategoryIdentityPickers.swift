#if os(iOS)
    import SwiftUI
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeCategoryIdentityPickers: View {
        @Binding var icon: CategoryIcon
        @Binding var color: CategoryColor?
        @Environment(\.colorSchemeContrast) private var contrast

        var body: some View {
            Picker(selection: $icon) {
                row(.tag)
                ForEach(CategoryIconGroup.all) { group in
                    Section {
                        ForEach(group.icons, id: \.self, content: row)
                    } header: {
                        LumenWords(String.LocalizationValue(group.title))
                    }
                }
            } label: {
                Text.shell("Icon")
            }
            .pickerStyle(.navigationLink)
            .accessibilityIdentifier("native.catalog.icon")
            Picker(selection: $color) {
                ForEach(CategoryColor.allCases, id: \.self) { color in
                    Label {
                        LumenWords(String.LocalizationValue(color.nativeTitle))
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

        private func row(_ icon: CategoryIcon) -> some View {
            Label {
                LumenWords(String.LocalizationValue(icon.nativeTitle))
            } icon: {
                Image(icon.rawValue, bundle: .presentation)
                    .symbolRenderingMode(contrast == .standard ? .hierarchical : .monochrome)
                    .foregroundStyle(Color.primary)
            }
            .tag(icon)
        }
    }
#endif
