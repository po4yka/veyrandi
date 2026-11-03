# Tasks

## 1. Business logic

- [x] 1.1 Add the capture models, the exact parser, the review rules, the summary, and the envelope with host tests (`swift test --filter NativeCapture`).
- [x] 1.2 Add the on-device adapters: Foundation Models proposals with the merge rule and its tests, Speech transcription, and Vision and PDFKit reading.

## 2. Interface

- [x] 2.1 Add the four methods to the Add chooser, the method steps, the crop step, the draft review, the Saved state, and the data review sheet, with EN and RU strings and the usage descriptions.
- [x] 2.2 Add UI tests for Text card to Saved and for the data review before Send.

## 3. Acceptance

- [x] 3.1 Moved to `verify-ai-entry-and-providers`: Run voice and camera capture on a physical device and record the speech module, the locale, and the permission prompts. Not run: no device was requested.
- [x] 3.2 Moved to `verify-ai-entry-and-providers`: Decide the open F-014, F-015, and F-016 items: cloud providers, planned payments from invoices, attachment retention.
