import SwiftUI
import VeyrandiPresentation

struct MacLight: View {
    var mood: LumenMood = .neutral
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    private static let seed = CGPoint(x: .random(in: 0...64), y: .random(in: 0...64))

    var body: some View {
        let calm = min(contrast == .increased ? 0.4 : 1, reduceTransparency ? 0.4 : 1)
        let strength = calm * (colorScheme == .dark ? 0.4 : 1)
        ZStack {
            Lumen.page
            GeometryReader { proxy in
                let frame = proxy.frame(in: .global)
                LumenLightField(
                    mood: mood, seed: Self.seed, time: 0, top: 52, reach: 420, crown: strength,
                    base: 0.7 * strength
                )
                .frame(width: max(frame.maxX, 1), height: max(frame.maxY, 1))
                .offset(x: -frame.minX, y: -frame.minY)
            }
            .clipped()
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

extension View {
    func macVeil(padding: CGFloat = Lumen.cardPadding) -> some View {
        self.padding(padding)
            .background { LumenVeilFill() }
            .overlay { LumenVeilEdge() }
    }
}

struct MacInspectorContent<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) { content }
                .frame(maxWidth: .infinity, alignment: .leading)
                .labeledContentStyle(InspectorValue())
                .macVeil()
                .padding()
        }
    }

    private struct InspectorValue: LabeledContentStyle {
        func makeBody(configuration: Configuration) -> some View {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                configuration.label.foregroundStyle(.secondary)
                Spacer(minLength: 0)
                configuration.content.multilineTextAlignment(.trailing)
            }
        }
    }
}

struct MacSheetPrivacy: ViewModifier {
    @AppStorage(VeyrandiMacApp.setting("macBookHidden")) private var locked = false
    @Environment(\.scenePhase) private var phase
    @Environment(\.amountsHidden) private var masked
    @Environment(\.dismiss) private var dismiss

    func body(content: Content) -> some View {
        let covered = locked || phase != .active || masked
        content
            .opacity(covered ? 0 : 1)
            .disabled(covered)
            .accessibilityHidden(covered)
            .overlay {
                if covered {
                    VStack(spacing: 12) {
                        Label("Content hidden", systemImage: "eye.slash")
                        if phase == .active {
                            Button("Close") { dismiss() }.keyboardShortcut(.cancelAction)
                        }
                    }.frame(maxWidth: .infinity, maxHeight: .infinity).background(.background)
                }
            }
    }
}
