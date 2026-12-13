import CoreTransferable
import SwiftUI
import UIKit
import UniformTypeIdentifiers
import VeyrandiApplication
import VeyrandiPersistence

final class ShareViewController: UIViewController {
    private var work: Task<Void, Never>?
    private var host: UIHostingController<ShareResult>?
    private var completed = false

    override func viewDidLoad() {
        super.viewDidLoad()
        NativeFailureLogSink.install()
        show(.loading)
        work = Task { [weak self] in await self?.receive() }
    }

    override func viewDidDisappear(_ animated: Bool) {
        super.viewDidDisappear(animated)
        work?.cancel()
        work = nil
    }

    private func receive() async {
        let items = (extensionContext?.inputItems as? [NSExtensionItem]) ?? []
        var texts: [String] = []
        for provider in items.flatMap({ $0.attachments ?? [] }) {
            guard !Task.isCancelled else { return }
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
        guard !Task.isCancelled, !completed else { return }
        let text = texts.joined(separator: "\n").trimmingCharacters(in: .whitespacesAndNewlines)
        let saved: Bool
        let request = NativeMessageCaptureRequest(spaceID: nil, text: text, receivedAt: Date())
        if let store = NativeMessageCaptureStore.shared(now: Date.init) {
            do {
                saved = try store.add(request)
            } catch {
                NativeFailureLog.record("share capture save", error)
                saved = false
            }
        } else {
            saved = false
        }
        show(.result(saved: saved, shortened: request.text != text))
    }

    private func show(_ state: ShareResult.State) {
        let result = ShareResult(state: state) { [weak self] in self?.finish(state) }
        if let host {
            host.rootView = result
            return
        }
        let host = UIHostingController(rootView: result)
        self.host = host
        addChild(host)
        host.view.frame = view.bounds
        host.view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        view.addSubview(host.view)
        host.didMove(toParent: self)
    }

    private func finish(_ state: ShareResult.State) {
        guard !completed else { return }
        completed = true
        work?.cancel()
        switch state {
        case .loading: extensionContext?.cancelRequest(withError: CocoaError(.userCancelled))
        case .result: extensionContext?.completeRequest(returningItems: nil)
        }
    }
}

extension NSItemProvider {
    @MainActor fileprivate func load<Value: Transferable & Sendable>(_ type: Value.Type) async -> Value? {
        await ShareTransfer<Value>().load(from: self)
    }
}

@MainActor
private final class ShareTransfer<Value: Transferable & Sendable> {
    private var continuation: CheckedContinuation<Value?, Never>?
    private var progress: Progress?

    func load(from provider: NSItemProvider) async -> Value? {
        guard !Task.isCancelled else { return nil }
        return await withTaskCancellationHandler {
            await withCheckedContinuation { reply in
                continuation = reply
                progress = provider.loadTransferable(type: Value.self) { result in
                    Task { @MainActor in
                        guard self.continuation != nil else { return }
                        switch result {
                        case .success(let value): self.finish(value)
                        case .failure(let error):
                            NativeFailureLog.record("share item load", error)
                            self.finish(nil)
                        }
                    }
                }
            }
        } onCancel: {
            Task { @MainActor in
                self.progress?.cancel()
                self.finish(nil)
            }
        }
    }

    private func finish(_ value: Value?) {
        continuation?.resume(returning: value)
        continuation = nil
        progress = nil
    }
}

private struct ShareResult: View {
    enum State {
        case loading
        case result(saved: Bool, shortened: Bool)
    }

    let state: State
    let done: () -> Void

    var body: some View {
        NavigationStack {
            VStack(spacing: 12) {
                switch state {
                case .loading:
                    ProgressView()
                case .result(let saved, let shortened):
                    Image(systemName: saved ? "checkmark.circle" : "exclamationmark.circle").font(.largeTitle)
                        .foregroundStyle(.secondary)
                    Text(saved ? "Saved for review in Veyrandi." : "Nothing was saved. Share text with an amount.")
                        .multilineTextAlignment(.center)
                    if shortened {
                        Text("The end of the shared text was too long to read.")
                            .multilineTextAlignment(.center)
                    }
                }
            }
            .padding()
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .toolbar {
                switch state {
                case .loading:
                    ToolbarItem(placement: .cancellationAction) { Button("Cancel", action: done) }
                case .result:
                    ToolbarItem(placement: .confirmationAction) { Button("Done", action: done) }
                }
            }
            .navigationTitle("Veyrandi").toolbarTitleDisplayMode(.inline)
        }
    }
}
