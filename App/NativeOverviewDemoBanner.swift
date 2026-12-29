import Foundation
import SwiftUI
import VeyrandiPresentation
import VeyrandiUI

@MainActor
struct NativeOverviewDemoBanner: View {
    @Environment(\.nativeOverviewReferenceDate) private var referenceDate
    @Environment(\.dynamicTypeSize) private var textSize
    @Environment(\.verticalSizeClass) private var verticalSizeClass
    @State private var detailsExpanded = false
    let action: () -> Void
    var disabled = false
    var inRoot = false
    var body: some View {
        if inRoot { line } else { boxed }
    }
    private var line: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 12) {
                HStack(alignment: .firstTextBaseline, spacing: 12) { labelContent }
                Spacer(minLength: 0)
                startButton
            }
            HStack(spacing: 12) {
                stackedLabel
                Spacer(minLength: 0)
                startButton
            }
            Menu {
                Button(action: action) { Text("Start with my data", bundle: Bundle.veyrandiUI) }
                    .disabled(disabled)
                    .accessibilityIdentifier("native.overview.demo.startOwn")
            } label: {
                HStack(spacing: 8) {
                    stackedLabel
                    Spacer(minLength: 0)
                    Image(systemName: "chevron.up.chevron.down").font(Font.allo(.subheadline))
                }
                .frame(minHeight: 44).contentShape(.rect)
            }
            .buttonStyle(.plain)
        }
        .lineLimit(1)
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        .accessibilityShowsLargeContentViewer()
    }
    private var boxed: some View {
        Group {
            if textSize.isAccessibilitySize {
                DisclosureGroup(isExpanded: $detailsExpanded) {
                    startButton
                } label: {
                    label
                }
            } else {
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 12) {
                        label; Spacer(minLength: 0); startButton
                    }
                    VStack(alignment: .leading, spacing: 8) {
                        label; startButton
                    }
                }
            }
        }
        .padding(.horizontal, 16).padding(.vertical, 4)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.fill.quaternary, in: RoundedRectangle(cornerRadius: 16))
    }
    private var label: some View {
        Group {
            if verticalSizeClass == .compact {
                ViewThatFits(in: .horizontal) {
                    HStack(alignment: .firstTextBaseline, spacing: 12) { labelContent }
                        .fixedSize(horizontal: true, vertical: false)
                    stackedLabel
                }
            } else {
                stackedLabel
            }
        }
    }
    private var stackedLabel: some View {
        VStack(alignment: .leading, spacing: 2) { labelContent }
    }
    private var name: some View {
        Text("Example data", bundle: Bundle.veyrandiUI)
            .font(Font.allo(.subheadline, weight: .medium)).foregroundStyle(Color.primary)
            .accessibilityIdentifier("native.overview.demo.label")
    }
    @ViewBuilder private var labelContent: some View {
        name
        if let referenceDate {
            Text(referenceDate, format: exampleDateFormat)
                .font(Font.allo(.footnote)).foregroundStyle(
                    Color("ShellSecondaryLabel", bundle: Bundle.presentation))
        }
    }
    private var exampleDateFormat: Date.FormatStyle {
        textSize.isAccessibilitySize ? .dateTime.day().month(.abbreviated) : .dateTime.day().month(.abbreviated).year()
    }
    private var startButton: some View {
        Button(action: action) {
            Text("Start with my data", bundle: Bundle.veyrandiUI).font(Font.allo(.subheadline))
        }
        .buttonStyle(.actionCapsule).disabled(disabled)
        .accessibilityIdentifier("native.overview.demo.startOwn")
    }
}
