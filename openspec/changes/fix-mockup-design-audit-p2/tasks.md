# Tasks

Each item: add a regression at the artifact boundary and observe the audited
failure; correct the artifact, observe green, update its handoff or notes and its
evidence file, review the atomic diff, and commit it on main.

## 1. Shared tokens (all artifacts)

- [x] T1 One secondary-label value; financial captions and hero currency on the caption token.
- [x] T2 Fees in olive in every artifact, the index token table, and the visual-system reference.

## 2. Root screens

- [x] R1 Icon tiles no longer inherit the dashboard `.tile` padding and direction.
- [x] R2 `.preview-sheet button` styles only action buttons, not rows or segments.
- [x] R3 Segmented controls keep a 32 pt track with a 44 pt hit area and one selected style.
- [x] R4 List sections use radius 26 at margin 20 with 52 pt rows.
- [x] R5 Category rows use the identity tile everywhere; stickers stay on chips and covers.
- [x] R6 Lead blocks show each figure once (Plans; the Planning and Overview elements are accepted, see evidence).
- [x] R7 Status labels in charts use a symbol in the status color and label-color text.
- [x] R8 Tab bar labels keep their size at larger text.
- [x] R9 Line breaks keep words, dates, and separator dots intact in EN and RU.
- [x] R10 Block headers push Envelopes, Upcoming, and Subscriptions pages (R10a); Record on a planned payment shows what it settles (R10b); the Trips report opens the trip page (R10c).
- [x] R11 Entry form: no errors before input, the app date format, unavailable methods look unavailable.
- [x] R12 Ask AI: no review text in the app layer, styled headings, one Cancel control, one clear next action.
- [x] R13 iPad: no empty columns, readable chart aspect, cover art inside the cover, bounded row width, 44 pt sidebar rows.
- [x] R14 Net worth chart labels do not overlap at RU xxL.
- [x] R15 App lock tile stays neutral while Off.
- [x] R16 Upcoming week grid: weekday case from the locale and tint selection.

## 3. Calendar

- [x] C1 `--tint-text` for tint text in dark appearance.
- [x] C2 Planned-occurrence ring with the root metrics and the neutral color.
- [x] C3 Recorded rows with the identity tile.
- [x] C4 Month grid with the root tile metrics, colors, past state, and `aria-pressed`.
- [x] C5 44 pt targets and the root motion tokens.
- [x] C6 EN and RU through the shared `lang` key.

## 4. Widgets

- [x] W1 `--tint-text` for tint text in dark appearance.
- [x] W2 Row counts from DESIGN.md §16 at size L.
- [x] W3 The stale small Budget keeps its bar.
- [x] W4 Lock Screen accessories have accessible names.
- [x] W5 The Trip figure uses the hero style.
- [x] W6 EN and RU through the shared `lang` key.

## 5. Card catalogs

- [x] K1 Current decision state after 2026-10-08 in both catalogs.
- [x] K2 Live Activity and notification privacy labels; no chip in a hidden sentence.
- [x] K3 No claim of story pages that the catalog does not show.
- [x] K4 Review keys `chips` and `lead` as in root.

## 6. Integrated validation

- [ ] V1 Run the complete Python suite, strict change validation, and `./tools/check.sh`; record the results.
- [ ] V2 Inspect the affected browser states and record the evidence and the unrun native checks.

## 7. Review follow-ups

- [x] RV1 The sheet action-button rule keeps its specificity, so component buttons keep their look (review of R2).
- [x] RV2 List pages: no stale Back target, focus returns to the opener, one column on iPad (review of R10a).
- [x] RV3 The date capsule is in every entry form, takes focus on a failed check, and shows a cleared date (review of R11).
- [x] RV4 Ask AI Cancel keeps focus on the page; dead CSS removed; wrapped segment rows do not overlap (review of R12 and R3).
