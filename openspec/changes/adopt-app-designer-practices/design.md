# Design

## Decisions

- **DESIGN.md wins.** Each adopted idea is checked against DESIGN.md. An idea that conflicts with an owner decision goes to taste review section D with its owner and reason. An idea that DESIGN.md does not decide (EN em dash, EN Title Case) stays an owner question (owner answer 2026-10-13).
- **Ideas, not text.** The source is a paid product with no license. The skills restate the ideas in Simplified Technical English. No sentence, word list, or code is copied; the phrase list of the audit starts from the existing taste review C2 list.
- **One critic per job.** A fresh critic each round changes taste and the scores do not converge. The critic is one subagent that the parent continues for each round. It reads renders, not the author's reasoning. The same reference serves mockups and native Simulator renders.
- **Audit checks stay evidence.** The new render audit checks are findings for a person to judge, like the existing ones. Text overlap compares only text in the same positioned or clipping container, so content that scrolls under floating chrome is not reported. Emoji detection uses emoji presentation, so arrows and symbols such as the trademark sign are not reported.
- **Selling screens on request.** No paywall is planned. The reference loads only when onboarding, purchase, or store asset work is requested, and it keeps the DESIGN.md section 12 setup decisions.
- **No reel tooling.** MP4 recording needs ffmpeg and a browser driver dependency. The motion skill keeps the review method (frozen frames, one moving element per beat) without new tools.

## Validation

Unit tests of the new audit checks with the stub layout, a mutation check of each new check, the skill verifier, `./tools/check.sh`, and strict validation of this change.
