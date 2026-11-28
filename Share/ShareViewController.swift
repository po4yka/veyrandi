import CoreTransferable
import SwiftUI
import UIKit
import UniformTypeIdentifiers
import VeyrandiApplication

final class ShareViewController: UIViewController {
    override func viewDidLoad() {
        super.viewDidLoad()
        NativeFailureLogSink.install()
        Task { await receive() }
    }

    private func receive() async {
        let items = (extensionContext?.inputItems as? [NSExtensionItem]) ?? []
        var texts: [String] = []
        for provider in items.flatMap({ $0.attachments ?? [] }) {
            if provider.hasItemConformingToTypeIdentifier(UTType.plainText.identifier),
                let text = await provider.load(String.self)
            {
                texts.append(text)
            } else if provider.hasItemConformingToTypeIdentifier(UTType.url.identifier),
                let url = await provider.load(URL.self)
            {
                texts.append(url.absoluteString)
            }
        }
        let text = texts.joined(separator: "\n").trimmingCharacters(in: .whitespacesAndNewlines)
        let saved: Bool
        let request = NativeMessageCaptureRequest(spaceID: nil, text: text, receivedAt: Date())
        if !text.isEmpty, request.holdsAmount, let store = NativeMessageCaptureStore.shared {
            do {
                try store.add(request)
                saved = true
            } catch {
                NativeFailureLog.record("share capture save", error)
                saved = false
            }
        } else {
            saved = false
        }
        show(saved: saved, shortened: request.text != text)
    }

    private func show(saved: Bool, shortened: Bool) {
        let host = UIHostingController(
            rootView: ShareResult(saved: saved, shortened: shortened) { [weak self] in
                self?.extensionContext?.completeRequest(returningItems: nil)
            })
        addChild(host)
        host.view.frame = view.bounds
        host.view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        view.addSubview(host.view)
        host.didMove(toParent: self)
    }
}

extension NSItemProvider {
    fileprivate func load<Value: Transferable & Sendable>(_ type: Value.Type) async -> Value? {
        await withCheckedContinuation { continuation in
            _ = loadTransferable(type: type) { result in
                switch result {
                case .success(let value): continuation.resume(returning: value)
                case .failure(let error):
                    NativeFailureLog.record("share item load", error)
                    continuation.resume(returning: nil)
                }
            }
        }
    }
}

private struct ShareResult: View {
    let saved: Bool
    let shortened: Bool
    let done: () -> Void

    var body: some View {
        NavigationStack {
            VStack(spacing: 12) {
                Image(systemName: saved ? "checkmark.circle" : "exclamationmark.circle").font(.largeTitle)
                    .foregroundStyle(.secondary)
                Text(saved ? "Saved for review in Veyrandi." : "Nothing was saved. Share text with an amount.")
                    .multilineTextAlignment(.center)
                if shortened {
                    Text("The end of the shared text was too long to read.")
                        .multilineTextAlignment(.center)
                }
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
