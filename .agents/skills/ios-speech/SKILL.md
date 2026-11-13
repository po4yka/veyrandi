---
name: ios-speech
description: Plan, implement, and verify on-device voice entry in Veyrandi with the iOS 26 Speech framework (SpeechAnalyzer, SpeechTranscriber, DictationTranscriber, AssetInventory) and AVAudioEngine capture. Use when work touches the Voice entry method, microphone or speech permissions, transcription, or turning a transcript into reviewable drafts.
---

# Veyrandi voice entry

Voice entry turns a spoken sentence into drafts that the person reviews. It never
saves a record without review. This skill states how to build that route with the
on-device Speech framework and how to verify it.

## Current state

`SpeechCaptureTranscriber` (`Sources/VeyrandiIntegrations/Capture`) captures with
an `AVAudioEngine` tap and transcribes with `SpeechAnalyzer`; the Voice step is
`Sources/VeyrandiUI/Capture/NativeCaptureVoiceInput.swift`. `project.yml` has the
microphone and speech recognition usage descriptions. The archived
change `openspec/changes/archive/2026-11-03-add-native-assisted-entry/` (`design.md`)
says that voice capture needs a device and that the Simulator tests do not cover it;
the active change `openspec/changes/verify-ai-entry-and-providers/` owns that device
run. The requirement "Native assisted entry methods" in
`openspec/specs/ledger-models/spec.md` owns the behavior. The
HTML mockup (`root-screens.handoff.md`, section Entry methods) proves no native
behavior.

## Owners

Each source owns its rules. Link to them; do not restate them.

| Topic | Owner |
| --- | --- |
| Scope and acceptance of voice drafts | [F-014](../../../docs/features/records/f-014-voice-and-text-drafts.md) |
| Consent, separation of device speech from remote interpretation | [F-076](../../../docs/features/experience/f-076-ai-consent-usage.md) |
| Add chooser, draft review, failure behavior | [DESIGN.md](../../../DESIGN.md) section 6 |
| Languages (EN and RU), currency never inferred from language | [Product decisions](../../../docs/product-decisions.md) |
| Model routes, run lifecycle, provisional output | [AI and insights](../../../docs/architecture/ai-and-insights.md) |
| Cancellation, permission denial, diagnostics content | [Execution and privacy](../../../docs/architecture/execution-and-privacy.md) |

F-014 leaves open: providers, on-device eligibility, languages, retention of
temporary input, and usage limits. Read the decisions that the archived change
`openspec/changes/archive/2026-11-03-add-native-assisted-entry/` and the synced spec record. Record each new decision in
a new OpenSpec change before you implement the parts that depend on it.

## Route

1. **Capture.** In a record audio session, after the microphone permission: an
   `AVAudioEngine` input tap on iOS 26, and `CaptureInputSequenceProvider` on
   iOS 27, where the tap is deprecated. Capture starts only from a visible control.
2. **Transcribe on device.** `SpeechAnalyzer` with one transcriber module for the
   entry language. Show volatile text as provisional; keep only final text.
3. **Edit.** The person can correct the transcript, or switch to the Text card.
4. **Interpret.** Analyze runs the text through the draft parser or an approved
   model route ([foundation-models](../foundation-models/SKILL.md) for the local
   model). Interpretation is a separate step with its own consent under F-076.
5. **Review.** The same AI draft review as the Text card: one card per item,
   uncertain values marked, Save selected.

The transcriber is local. A remote model for interpretation is a different
recipient and needs its own consent and route; never send audio.

## Key rules

- **Module per language.** Resolve the locale with
  `SpeechTranscriber.supportedLocale(equivalentTo:)` first, then
  `DictationTranscriber.supportedLocale(equivalentTo:)`. On the macOS 27 host on
  2026-10-12, `SpeechTranscriber` listed no Russian locale and
  `DictationTranscriber` listed `ru_RU`. Check the iOS device in the same way; do
  not hard-code a module per language.
- **Models.** `AssetInventory.status(forModules:)` decides the state. The
  download comes from Apple's servers and needs a network: start it only after
  the person asks. No audio leaves the device for `SpeechAnalyzer` modules.
- **Permissions.** Capture needs the microphone permission and
  `NSMicrophoneUsageDescription`. Apple's permission article states that speech
  recognition authorization applies to `SFSpeechRecognizer`, and that
  `SpeechAnalyzer` modules do not send audio to Apple's servers. The same article
  also states: if `NSSpeechRecognitionUsageDescription` is not present, "your app
  will crash when it attempts to request authorization or use the APIs of the
  Speech framework". Whether `SpeechAnalyzer` alone needs that key is not
  verified: test it on a device in the implementing change, and record the result.
- **Legacy route.** `SFSpeechRecognizer` is a fallback only with
  `requiresOnDeviceRecognition = true` and `supportsOnDeviceRecognition == true`.
  Without on-device support it sends audio to Apple: that is a remote recipient.
- **Amounts.** A transcript is text, not a value. Parse amounts to exact decimal
  types, never through `Double`. The observed English fixture "Coffee four fifty"
  became "Coffee 450": an amount from speech is uncertain until reviewed. Follow
  [ios-amount-display](../ios-amount-display/SKILL.md) and never infer the
  currency from the language.
- **No storage, no logs.** Do not write audio or transcript text to logs,
  diagnostics, crash reports, analytics, or files. Keep audio in memory only. A
  stored recording needs a feature decision on retention.
- **Cancellation.** Capture and analysis run in one structured task. Cancel,
  dismiss, a scene change, or an audio interruption stops capture, ends the
  analyzer, and saves nothing. The transcript stays for editing when the person
  stopped on purpose. Use [swift-concurrency](../swift-concurrency/SKILL.md).

## References

- [Speech API](references/speech-api.md): module choice, model installation,
  audio session, capture and conversion for iOS 26.0, analyzer lifecycle,
  interruptions, iOS 27 capture and conversion, and the legacy route. Snippets
  typecheck for iOS 26.0 and iOS 27.0 with the project settings.
- [Review, accessibility, privacy, and tests](references/review-and-tests.md):
  UI states, VoiceOver during capture, parser rules, privacy review, and the test
  plan.

## Related skills

- [ios-privacy](../ios-privacy/SKILL.md): usage descriptions, privacy manifest,
  collected data, diagnostics.
- [ios-accessibility](../ios-accessibility/SKILL.md): the recording control,
  live text, and the review cards.
- [ios-localization](../ios-localization/SKILL.md): EN and RU copy of the states.
- [swift-testing-expert](../swift-testing-expert/SKILL.md) and
  [ios-build-test](../ios-build-test/SKILL.md): test lanes.

## Completion

The change records the module and locale observed on each tested device, the
permission prompts that appeared, the states covered by tests, and each check
that did not run (for example a Russian model that was not installed, or the
Simulator microphone).
