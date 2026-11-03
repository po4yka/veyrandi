#if os(iOS)
    import SwiftUI
    import VeyrandiApplication

    /// What each provider keeps, as the provider documents it, in one place for Settings and the data review. No
    /// zero-retention promise is made.
    enum NativeAIRetention {
        /// `retainsData` is known for one chosen model; without it, the lines cover every model of the provider.
        static func lines(_ provider: NativeAIProvider, retainsData: Bool? = nil) -> [LocalizedStringKey] {
            switch provider {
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
                    "OpenRouter forwards each request to the provider of the model.",
                    "Only endpoints that collect and keep no data are allowed, with no fallback.",
                ]
            }
        }
    }

    /// The retention lines of one provider as one footnote.
    struct NativeAIRetentionNote: View {
        let provider: NativeAIProvider
        var retainsData: Bool?

        var body: some View {
            let lines = NativeAIRetention.lines(provider, retainsData: retainsData)
            VStack(alignment: .leading, spacing: 2) {
                ForEach(lines.indices, id: \.self) { Text.shell(lines[$0]) }
            }
            .font(.footnote).foregroundStyle(.secondary)
            .accessibilityElement(children: .combine)
        }
    }
#endif
