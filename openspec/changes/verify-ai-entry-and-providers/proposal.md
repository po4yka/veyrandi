# Proposal

## Why

AI-assisted entry (`add-native-assisted-entry`), the own-key providers
(`add-byok-cloud-ai`), and record attachments are implemented and archived. Their
remaining checks need a physical device, real provider keys, or an owner decision,
which no implementing session had. This change keeps those checks in one place.

## What Changes

- Record device evidence for voice capture, the speech model download, the
  document camera, the photo picker, and on-device model proposals.
- Record live evidence for each provider with a real key and for OpenRouter
  sign-in with a real account.
- Record renders of the new screens in Russian, dark mode, larger text, iPad, and
  VoiceOver.
- Decide whether invoices and bills create planned payments, and whether
  attachments join the data export.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `test-validation`: adds the device and live-provider evidence that AI entry and
  the own-key providers need before they count as verified.

## Impact

Evidence and decisions only. A finding that needs a code change opens its own change.
