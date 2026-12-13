import CoreTransferable
import SwiftUI
import UIKit
import UniformTypeIdentifiers
import VeyrandiApplication

final class ShareViewController: UIViewController {
    private var work: Task<Void, Never>?
    private var host: UIHostingController<ShareResult>?
    private var completed = false
    private var pending: (text: String, receivedAt: Date)?

    override func viewDidLoad() {
        super.viewDidLoad()
        NativeFailureLogSink.install()
        readItems()
    }

    private func readItems() {
        guard !completed, work == nil else { return }
        show(.loading)
        work = Task { [weak self] in
            await self?.receive()
            self?.work = nil
        }
    }

    override func viewDidDisappear(_ animated: Bool) {
        super.viewDidDisappear(animated)
        work?.cancel()
        work = nil
    }

    private func receive() async {
        let items = (extensionContext?.inputItems as? [NSExtensionItem]) ?? []
        guard items.allSatisfy({ $0.attachments?.isEmpty == false }) else {
            show(.readFailed)
            return
        }
        var texts: [String?] = []
        for provider in items.flatMap({ $0.attachments ?? [] }) {
            guard !Task.isCancelled else { return }
            if provider.hasItemConformingToTypeIdentifier(UTType.plainText.identifier) {
                texts.append(await provider.load(String.self))
            } else if provider.hasItemConformingToTypeIdentifier(UTType.url.identifier) {
                texts.append(await provider.load(URL.self)?.absoluteString)
            } else {
                texts.append(nil)
            }
        }
        guard !Task.isCancelled, !completed else { return }
        guard let text = NativeMessageCaptureRequest.sharedText(texts) else {
            show(.readFailed)
            return
        }
        pending = (text, Date())
        submit()
    }

    private func submit() {
        guard !completed, let pending else { return }
        let submission = NativeMessageCaptureStore.submit(
            pending.text, spaceID: nil, receivedAt: pending.receivedAt,
            to: NativeMessageCaptureStore.shared(now: Date.init))
        if submission != .unavailable { self.pending = nil }
        show(.result(submission))
    }

    private func show(_ state: ShareResult.State) {
        let result = ShareResult(
            state: state, done: { [weak self] in self?.finish(state) },
            retry: { [weak self] in
                if case .readFailed = state { self?.readItems() } else { self?.submit() }
            })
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
        case .readFailed, .result: extensionContext?.completeRequest(returningItems: nil)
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
        case loading, readFailed
        case result(NativeMessageCaptureStore.Submission)
    }

    let state: State
    let done: () -> Void
    let retry: () -> Void

    var body: some View {
        NavigationStack {
            VStack(spacing: 12) {
                switch state {
                case .loading:
                    ProgressView()
                case .readFailed:
                    Text("Could not read all shared items. Nothing was saved.")
                    Button("Retry", action: retry)
                case .result(.unavailable):
                    Text("The message could not be saved.")
                    Button("Retry", action: retry)
                case .result(.saved(let shortened)):
                    Text("Saved for review in Veyrandi.")
                    if shortened { Text("The end of the shared text was too long to read.") }
                case .result(.noAmount(let shortened)):
                    Text("Nothing was saved. Share text with an amount.")
                    if shortened { Text("The end of the shared text was too long to read.") }
                }
            }
            .multilineTextAlignment(.center)
            .padding()
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .toolbar {
                switch state {
                case .loading:
                    ToolbarItem(placement: .cancellationAction) { Button("Cancel", action: done) }
                case .readFailed, .result:
                    ToolbarItem(placement: .confirmationAction) { Button("Done", action: done) }
                }
            }
            .navigationTitle("Veyrandi").toolbarTitleDisplayMode(.inline)
        }
    }
}
