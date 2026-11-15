# Review, accessibility, privacy, and tests

## States

The Voice method is one screen in the Add sheet. Each state has a visible next
step, and the Text card and the form stay available (DESIGN.md section 6).

| State | Shows | Next step |
| --- | --- | --- |
| Ready | Language and a Start recording control | Start |
| Microphone not decided | Short reason, then the system prompt on Start | Allow or Don't Allow |
| Microphone denied | Reason and an Open Settings link | Text card or form |
| Language not supported | The language and the alternatives | Text card or form |
| Model not installed | The language and a Download control | Download, or Text card |
| Model downloading | The language and the download progress; no Download control | Wait, Cancel, or Text card |
| Download failed or offline | The failure and Retry | Retry, Text card, or form |
| Listening | Recording status and the provisional text | Done or Cancel |
| Interrupted | The final text so far, editable | Edit, Analyze, or record again |
| Stopped | The final transcript in an editable text field | Analyze or Cancel |
| Analyzing | The run status; the transcript stays visible | Cancel |
| Review | The AI draft review, the same as the Text card | Save selected |

Cancel in any state saves nothing (F-014 acceptance). Dismiss with text asks Keep
editing or Discard (DESIGN.md section 6). The retired root handoff proposed Save as
draft as a middle answer; DESIGN.md does not decide it yet.

## Accessibility

- The recording control is one button whose label states the next action:
  "Start recording" or "Stop recording". Its hit region is at least 44 × 44 pt.
- The microphone hears VoiceOver speech. While listening, post no announcements
  and do not make the provisional text a live region. After Stop, move focus to
  the transcript field, so VoiceOver reads the final text once.
- A level meter or waveform is decorative: hide it from accessibility. Under
  Reduce Motion, show a static recording indicator.
- The transcript field and the review cards follow
  [ios-accessibility](../../ios-accessibility/SKILL.md), including larger text and
  spoken amounts.

## Transcript to drafts

The transcript is untrusted input text. The parser and the review own the
meaning.

- Amounts are exact decimal values from the domain. A spoken number is
  ambiguous: a synthetic English fixture "Coffee four fifty and lunch twelve euros"
  became "Coffee 450 and lunch €12" on the macOS 27 host. Mark an amount as
  uncertain when the words allow more than one value, and require review.
- The currency comes from words in the transcript or from the account. Never from
  the speech locale, the language, or the region
  ([product decisions](../../../../docs/product-decisions.md)). A currency symbol
  that the transcriber inserted is a candidate, not a decision.
- A spoken date such as "yesterday" resolves against the device time zone
  captured at entry, under
  [F-083](../../../../docs/features/experience/f-083-locale-calendar-currency.md).
- One sentence can hold several items; each becomes a separate draft (F-014).
- The parser has no ledger authority. A draft saves only after Save selected.
- Format values in the review with
  [ios-amount-display](../../ios-amount-display/SKILL.md).

## Privacy

- Audio stays in memory for the recording and is released after Stop. Store no
  audio file unless a feature document decides retention.
- No transcript, partial text, contextual string, or audio metadata in logs,
  `Logger` messages, signposts, crash reports, diagnostics, analytics, or test
  artifacts. Log only state names and error codes.
- The Speech analyzer models download from Apple's servers; audio does not.
  `SFSpeechRecognizer` without on-device recognition sends audio to Apple. That
  route needs an F-076 decision.
- Interpretation by a remote model sends text to a recipient: it needs consent
  and a route under F-076 and the
  [AI architecture](../../../../docs/architecture/ai-and-insights.md).
- Review `NSMicrophoneUsageDescription`, its RU text in
  `App/InfoPlist.xcstrings`, and `App/PrivacyInfo.xcprivacy` (and the manifest of each
  extension that the change touches) with
  [ios-privacy](../../ios-privacy/SKILL.md) in the implementing change.

## Tests

Select lanes with `docs/testing.md`.

| Boundary | Test | Lane |
| --- | --- | --- |
| Parser | Swift Testing with transcript strings in EN and RU: several items, ambiguous numbers, a currency word, a currency symbol, relative dates, no amount | Package tests (`./tools/check.sh`) |
| Voice session states | A fake transcription source behind a protocol: denied, unsupported language, model missing, download failure, interruption, cancel saves nothing, Stop keeps the final text | Package tests |
| Speech fixtures | Synthetic audio files (for example made with the macOS `say` command) through `SpeechAnalyzer.analyzeSequence(from:)`; compare final text loosely, not exactly | No lane runs these yet; a new lane needs a change to `tools/test-ios.sh` and `docs/testing.md`. Until then, run them as a manual check with an installed model and record the result in `evidence.md` |
| UI | The Voice screen with an injected fake source: each state, VoiceOver labels, larger text, EN and RU | `ui` lane on a dedicated Simulator |
| Capture | Real microphone, real model, interruption by a call or Siri | Physical device, only on explicit request |

On an iOS 27 Simulator, a UI test can turn on VoiceOver with
`XCUIDevice.shared.voiceOverService` (Xcode 27, iOS 27.0) and read each
`moveForward().utterance`. Use it inside `if #available(iOS 27, *)` to check the
labels and the focus move to the transcript after Stop. A person still checks
the iOS 26 behavior and the speech quality.

Observed on the macOS 27 host on 2026-10-12: an English fixture transcribed with
`SpeechTranscriber` without a download. The Russian `DictationTranscriber` model
reported `supported`, not `installed`; the Russian fixture did not run.
Microphone capture and model availability in the iOS Simulator were not checked.
A speech fixture test needs an installed model, so keep it out of the default
gate and record the model state in the evidence.

Fixture audio is synthetic and has no personal data. Do not commit a recording
of a real person.
