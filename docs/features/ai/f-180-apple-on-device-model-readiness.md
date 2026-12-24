# F-180 — Apple on-device model readiness

Status: In the app.

## Purpose

Make local analysis available when device, operating system, model, and language support the task.

## Scope

- Use Apple SystemLanguageModel on eligible iOS 26 or later devices; keep normal financial functions available elsewhere.
- Check runtime availability before each analysis. Distinguish unsupported hardware or region, disabled Apple Intelligence, and an unfinished model download.
- Check the selected input and output languages against runtime language support. App interface localization does not prove model support.
- Recheck readiness after settings, language, or operating system changes. Use availability guards for later APIs.
- Explain recovery without changing system settings, downloading a model, or selecting external processing on behalf of the user.

## Acceptance

- A ready local model can start the selected analysis; an unavailable model shows its reason and preserves the original financial view.
- An unsupported language or pending download stops generation. The user can keep using reports or explicitly select another eligible path.
- An iOS 26 installation does not call APIs that require a newer operating system.

## Dependencies and decisions

Reuse F-160 routing, F-076 consent, and F-083 localization. The technical requirements are in [Foundation Models](../../ai/foundation-models.md). Device support and language availability must be checked at runtime; no fixed device list is a permanent product contract.
