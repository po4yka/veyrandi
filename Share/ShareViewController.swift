import SwiftUI
import UIKit
import UniformTypeIdentifiers
import VeyrandiApplication

/// The Veyrandi share extension. It saves shared text, such as a bank notification or receipt text, for review in
/// the app. It reads no book and makes no record: the app turns the text into unsaved drafts.
final class ShareViewController: UIViewController {
    override func viewDidLoad() {
        super.viewDidLoad()
        Task { await receive() }
    }

    private func receive() async {
        let items = (extensionContext?.inputItems as? [NSExtensionItem]) ?? []
        var texts: [String] = []
        for provider in items.flatMap({ $0.attachments ?? [] }) {
            if provider.hasItemConformingToTypeIdentifier(UTType.plainText.identifier),
                let text = try? await provider.loadItem(forTypeIdentifier: UTType.plainText.identifier) as? String
            {
                // The app reads no more than the capture limit, so a very long note is cut here.
                texts.append(String(text.prefix(NativeCaptureInput.textLimit)))
            } else if provider.hasItemConformingToTypeIdentifier(UTType.url.identifier),
                let url = try? await provider.loadItem(forTypeIdentifier: UTType.url.identifier) as? URL
            {
                texts.append(url.absoluteString)
            }
        }
        let text = texts.joined(separator: "\n").trimmingCharacters(in: .whitespacesAndNewlines)
        let saved: Bool
        let request = NativeMessageCaptureRequest(spaceID: nil, text: text, receivedAt: Date())
        // The app removes a message without an amount, so such a text is not kept and not called saved.
        if !text.isEmpty, request.holdsAmount, let store = NativeMessageCaptureStore.shared {
            saved = (try? store.add(request)) != nil
        } else {
            saved = false
        }
        show(saved: saved)
    }

    private func show(saved: Bool) {
        let host = UIHostingController(
            rootView: ShareResult(saved: saved) { [weak self] in
                self?.extensionContext?.completeRequest(returningItems: nil)
            })
        addChild(host)
        host.view.frame = view.bounds
        host.view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        view.addSubview(host.view)
        host.didMove(toParent: self)
    }
}

private struct ShareResult: View {
    let saved: Bool
    let done: () -> Void

    var body: some View {
        NavigationStack {
            VStack(spacing: 12) {
                Image(systemName: saved ? "checkmark.circle" : "exclamationmark.circle").font(.largeTitle)
                    .foregroundStyle(.secondary)
                Text(saved ? "Saved for review in Veyrandi." : "Nothing was saved. Share text with an amount.")
                    .multilineTextAlignment(.center)
            }
            .padding()
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("Done", action: done) }
            }
            .navigationTitle("Veyrandi").toolbarTitleDisplayMode(.inline)
        }
    }
}
