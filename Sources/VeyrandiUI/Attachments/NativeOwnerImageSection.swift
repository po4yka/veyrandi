#if os(iOS)
    import PhotosUI
    import SwiftUI
    import UIKit
    import VeyrandiApplication
    import VeyrandiCore

    /// The optional image of a holding or a goal. The file stays in the attachment store; the owner names it.
    struct NativeOwnerImageSection: View {
        let owner: NativeAttachmentOwner
        let image: ScopedReference<Attachment>?
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(\.nativeAttachmentStore) private var store
        @Environment(NativeLedgerSession.self) private var ledger
        @State private var picture: UIImage?
        @State private var photo: PhotosPickerItem?
        @State private var failure: NativeAttachmentFailure?
        @State private var busy = false

        var body: some View {
            if let store {
                Section {
                    if let picture {
                        Image(uiImage: picture).resizable().scaledToFit().frame(maxHeight: 240)
                            .clipShape(.rect(cornerRadius: 12))
                            .accessibilityLabel(Text.shell("Image"))
                            .accessibilityIdentifier("native.owner.image")
                    }
                    actions(store)
                    if let failure { Text.shell(NativeTransactionAttachments.message(failure)) }
                }
                .task(id: image?.id) { await load(store) }
                .onChange(of: photo) { _, item in replace(with: item, in: store) }
            }
        }

        @ViewBuilder private func actions(_ store: any NativeAttachmentStore) -> some View {
            // The picker label closure is not main-actor isolated, so it reads a captured bundle.
            let bundle = VeyrandiTypography.localizationBundle
            let adding = image == nil
            PhotosPicker(selection: $photo, matching: .images) {
                Label {
                    Text(adding ? "Add image" : "Replace image", bundle: bundle)
                } icon: {
                    Image(systemName: "photo.badge.plus")
                }
            }
            .disabled(busy || ledger.isSaving)
            .accessibilityIdentifier("native.owner.image.add").nativeWriteControl()
            if let image {
                Button(role: .destructive) {
                    run { try await change(to: nil, removing: image.id, in: store) }
                } label: {
                    Text.shell("Remove image")
                }
                .disabled(busy || ledger.isSaving)
                .accessibilityIdentifier("native.owner.image.remove").nativeWriteControl()
            }
        }

        private func load(_ store: any NativeAttachmentStore) async {
            guard let image else { picture = nil; return }
            do {
                picture = UIImage(data: try await store.content(of: image.id))
            } catch {
                picture = nil; failure = .damaged
            }
        }

        private func replace(with item: PhotosPickerItem?, in store: any NativeAttachmentStore) {
            guard let item else { return }
            photo = nil
            run {
                guard let data = try await item.loadTransferable(type: Data.self),
                    let content = await NativeAttachmentImage.photo(data)
                else { throw NativeAttachmentFailure.unsupported }
                let added = try await store.add(
                    content, contentType: NativeAttachmentContent.jpeg, to: owner, at: Date())
                do {
                    try await change(to: added.id, removing: image?.id, in: store)
                } catch {
                    // An unknown outcome can be a saved change that names this file, so the file stays.
                    if ledger.failure != .unknownOutcome { try? await store.remove(added.id) }
                    throw error
                }
            }
        }

        /// Names the new image in the ledger first; the earlier file leaves the store only after that commit.
        private func change(
            to new: EntityID<Attachment>?, removing old: EntityID<Attachment>?, in store: any NativeAttachmentStore
        ) async throws {
            guard let read = ledger.financialRead else { throw NativeAttachmentFailure.storeUnavailable }
            let instant = NativeFinancialDay.instant(referenceDate)
            let prepared = try NativeOwnerImagePreparation.prepare(
                owner: owner, image: new, read: read, deviceID: ledger.deviceID, operationID: UUID(), at: instant)
            guard await ledger.commitOnce(prepared.command, expectedBasis: prepared.expectedBasis, at: instant) else {
                throw NativeAttachmentFailure.storeUnavailable
            }
            if let old { try? await store.remove(old) }
        }

        private func run(_ work: @escaping () async throws -> Void) {
            guard !busy else { return }
            busy = true; failure = nil
            Task {
                defer { busy = false }
                do { try await work() } catch {
                    failure = error as? NativeAttachmentFailure ?? .storeUnavailable
                }
            }
        }
    }
#endif
