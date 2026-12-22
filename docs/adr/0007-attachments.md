# 0007. Decisions in Attachments

Status: Accepted

## Context

These decisions were code comments. ADR 0001 removed the comments and moved
the decisions here. Each entry names the file that holds the code.

## Decisions

### VeyrandiApplication: Attachments

- A NativeAttachment never changes the amount, the account, or the payment state of its record. (`Sources/VeyrandiApplication/Attachments/NativeAttachments.swift`)
- Photos are stored as JPEG and documents as PDF. The app converts other images before it stores them. (`Sources/VeyrandiApplication/Attachments/NativeAttachments.swift`)
- NativeAttachmentArchiveReading reads only the given owners of one book. Rows of other owners stay out of reach. (`Sources/VeyrandiApplication/Attachments/NativeAttachments.swift`)
- With content, a changed body stops the read. A total over the backup limit stops it before bodies load. (`Sources/VeyrandiApplication/Attachments/NativeAttachments.swift`)
- NativeAttachmentStore.content(of:) reports a changed or missing body as damaged. (`Sources/VeyrandiApplication/Attachments/NativeAttachments.swift`)
- The image of a holding or goal stays in the attachment store, and the owner names it. Records, values and cash stay as entered. (`Sources/VeyrandiApplication/Attachments/NativeOwnerImagePreparation.swift`)
- A photo or a document of an owned item stays in the attachment store, and the owner is the item of the Life book. The backup reads it with the owners of the Life book. Sync does not carry it. (`Sources/VeyrandiApplication/Data/NativeDataAttachmentArchive.swift`)

### VeyrandiPersistence: Attachments

- The body stays inside the store file, so deleting the stores of a book deletes every attachment. (`Sources/VeyrandiPersistence/Attachments/SwiftDataAttachmentStore.swift`)

### VeyrandiPersistence: Backup

- A row with an unknown owner kind fails the read. A backup must not omit it silently. (`Sources/VeyrandiPersistence/Attachments/SwiftDataAttachmentStore.swift`)
- The archive holds content as Base64 text, so the code checks the encoded size before any body loads. (`Sources/VeyrandiPersistence/Attachments/SwiftDataAttachmentStore.swift`)

### VeyrandiUI: Attachments

- Photo preparation applies the orientation, limits the long side to 2,400 pixels, and writes JPEG. Every photo then fits the size limit, and no location or camera metadata is kept. (`Sources/VeyrandiUI/Attachments/NativeAttachmentImage.swift`)
- A PDF must fit the attachment limit as it is. A photo only needs to fit after conversion. (`Sources/VeyrandiUI/Attachments/NativeAttachmentImage.swift`)
- An unknown outcome can be a saved change that names this file, so the code keeps the file. (`Sources/VeyrandiUI/Attachments/NativeOwnerImageSection.swift`)
- The ledger names the new image first. The earlier file leaves the store only after that commit. (`Sources/VeyrandiUI/Attachments/NativeOwnerImageSection.swift`)
- Adding or removing an attachment never changes the record itself. (`Sources/VeyrandiUI/Attachments/NativeTransactionAttachments.swift`)
- A running add or remove finishes even when its row scrolls away or the page closes, because the person chose it. The handle keeps a second run from starting. (`Sources/VeyrandiUI/Attachments/NativeTransactionAttachments.swift`)
- A confirmed removal during a slow add is not dropped. It runs after the work in progress. (`Sources/VeyrandiUI/Attachments/NativeTransactionAttachments.swift`)

### VeyrandiUI: Hidden mode

- A receipt shows amounts, so hidden mode hides the attachments too. (`Sources/VeyrandiUI/Attachments/NativeTransactionAttachments.swift`)

### VeyrandiUI: SwiftUI concurrency

- The PhotosPicker label closure is not main-actor isolated, so it reads a captured localization bundle. (`Sources/VeyrandiUI/Attachments/NativeOwnerImageSection.swift`)
- The PhotosPicker label closure is not main-actor isolated, so it reads a captured localization bundle. (`Sources/VeyrandiUI/Attachments/NativeTransactionAttachments.swift`)

### VeyrandiUI: SwiftUI dialogs

- The page hosts the removal question, because a dialog on a row does not appear after a swipe. (`Sources/VeyrandiUI/Attachments/NativeTransactionAttachments.swift`)

### VeyrandiUI: SwiftUI layout

- The viewer belongs to the row. On a Section a modifier applies to its header, rows, and footer, and the sheet closes itself. Hidden amounts remove the row and close the viewer. (`Sources/VeyrandiUI/Attachments/NativeTransactionAttachments.swift`)
