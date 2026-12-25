#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiPresentation

    enum NativeAIRetention {
        static var forwarding: LocalizedStringKey { "OpenRouter forwards each request to the provider of the model." }

        static func lines(_ provider: NativeAIProvider, retainsData: Bool? = nil) -> [LocalizedStringKey] {
            switch provider {
            case .chatGPTPlan: ["Veyrandi sends the selected data to OpenAI using your ChatGPT plan."]
            case .openAI:
                [
                    "Veyrandi asks OpenAI not to store the response.",
                    "OpenAI keeps abuse-monitoring logs for up to 30 days.",
                ]
            case .anthropic:
                switch retainsData {
                case true?: ["Anthropic keeps data of this model for 30 days."]
                case false?: ["Anthropic does not train on API data without permission."]
                case nil:
                    [
                        "Anthropic does not train on API data without permission.",
                        "Some models keep data for 30 days. The model list marks them.",
                    ]
                }
            case .openRouter:
                [
                    forwarding,
                    "Only endpoints that collect and keep no data are allowed, with no fallback.",
                ]
            }
        }
    }

    struct NativeAIRetentionNote: View {
        let provider: NativeAIProvider
        var retainsData: Bool?

        var body: some View {
            let lines = NativeAIRetention.lines(provider, retainsData: retainsData)
            VStack(alignment: .leading, spacing: 2) {
                ForEach(lines.indices, id: \.self) { Text.shell(lines[$0]) }
            }
            .font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
            .accessibilityElement(children: .combine)
        }
    }
#endif
