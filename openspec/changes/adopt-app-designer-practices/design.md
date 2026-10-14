# Design

## Decisions

- **DESIGN.md wins.** Each adopted idea is checked against DESIGN.md. An idea that conflicts with an owner decision goes to taste review section D with its owner and reason. On 2026-10-14 the owner asked for the better rule of each conflict to become the project rule. Kept from DESIGN.md: no gradients or aura cards, no richness source on each screen, no display or serif type, directions that differ in structure only, iPhone and iPad only, and no cross-app history. These keep a calm, neutral, native finance app. Adopted from the skill: English sentence case and no English em dash (DESIGN.md section 2; most native strings and mockup English text already follow both; the exceptions are listed in evidence.md), native motion recordings with `simctl` (Xcode supplies it, so no dependency), and contrast as a gate (the owner adopted floors on 2026-10-13; the `rebuild-color-system` change owns the DESIGN.md section 11 edit, so this change does not edit section 11).
- **Ideas, not text.** The source is a paid product with no license. The skills restate the ideas in Simplified Technical English. No sentence, word list, or code is copied; the phrase list of the audit starts from the existing taste review C2 list.
- **One critic per job.** A fresh critic each round changes taste and the scores do not converge. The critic is one subagent that the parent continues for each round. It reads renders, not the author's reasoning. The same reference serves mockups and native Simulator renders.
- **Audit checks stay evidence.** The new render audit checks are findings for a person to judge, like the existing ones. Text overlap compares only text in the same positioned or clipping container, so content that scrolls under floating chrome is not reported. Emoji detection uses emoji presentation, so arrows and symbols such as the trademark sign are not reported.
- **Selling screens on request.** No paywall is planned. The reference loads only when onboarding, purchase, or store asset work is requested, and it keeps the DESIGN.md section 12 setup decisions.
- **No reel tooling for mockups.** A browser recording needs ffmpeg and a browser driver dependency, so mockups show frozen frames. Native motion is recorded with `xcrun simctl io recordVideo`.
- **Em dash finding.** `render-audit.js` reports an em dash in text with no Cyrillic letters. Russian text keeps its dash, and the audit reads one language per state.

## Validation

Unit tests of the new audit checks with the stub layout, a mutation check of each new check, the skill verifier, `./tools/check.sh`, and strict validation of this change.
