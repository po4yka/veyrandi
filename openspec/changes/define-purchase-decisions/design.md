# Design

## Context

See `proposal.md` for motivation. Wishlist items are purchase plans (F-059). Forecasts, goals, funding, plan actuals, refunds, reminders, capture, and Shortcuts actions have their own owners. This change connects them into one decision path and adds the records that the path needs.

## Goals / Non-Goals

**Goals:** One Purchase decisions family with a ledger-based purchase check, a price-based wait with optional reflection, recorded outcomes, estimated not-spent amounts, purchase reviews and return windows, personal patterns, commitments with delayed loosening, challenges evaluated from actuals, a Shortcuts and Siri check action, Wallet tap feedback, and a financing cost check.

**Non-Goals:** App implementation, final visual design, blocking of payments or apps, badges or other gamification, shop price tracking, a browser extension, new dependencies, or schema compatibility.

## Decisions

- A purchase check is a derived result with labeled lines. It gives no score or verdict. Buy now, Wait, and Skip have equal weight (owner decision 2026-10-11).
- A wait is a property of the existing purchase plan. A second wishlist record would duplicate funding and actual matching.
- The wait tier is fixed when the wait starts. A later price edit cannot shorten it; the user can extend it or decide early.
- A not-spent amount is an estimate with its own total. Only a confirmed transfer or funding allocation changes goal progress. This also resolves the open question in F-058.
- A match between a wait and an actual is a candidate until the user confirms it.
- A commitment becomes stricter at once and less strict only after a fixed delay (selected default 48 hours). It changes checks, tiers, and alerts. It cannot block a payment or an entry.
- Personal patterns show a rate only with 5 or more answers in a group, so small samples do not produce claims.
- Wallet tap feedback uses the draft and says "Not confirmed". Totals use confirmed actuals only.
- Financing fees and interest are user inputs. Each future payment is a forecast obligation, and the purchase cost is counted once.
- Product copy is neutral and does not shame the user.

## Future test boundaries

Pure core boundaries own check lines, tier selection, wait end times, match candidates, variance, not-spent totals, review eligibility, pattern rates and minimum samples, commitment effective times, challenge status, and financing totals. Test them with Swift Testing through public calculation services and synthetic exact decimals: missing budget, missing pay basis, missing rate, negative capacity, price edits during a wait, two match candidates, skip then buy, deleted and refunded actuals, cancelled pending changes, unreviewed drafts in a challenge scope, and declined Wallet triggers. Persistence owns plan waits, decisions, reviews, commitments, and challenges. UI and e2e checks must cover the check sheet, decide sheet, review sheet, commitments, privacy of lock-screen text, and recovery after a failed save.

## Risks / Trade-offs

- A not-spent total looks like savings → separate label, separate total, and an explicit move-to-goal command.
- A wait feels paternalistic → equal-weight actions, decide early is allowed, reflection is optional.
- Small samples produce false patterns → minimum of 5 answers per group.
- Commitments look enforceable → state that the app cannot block a payment.
- Wallet triggers are unreliable → drafts only, "Not confirmed" label, no effect on totals.

## Later implementation decisions

Navigation placement, visual layout, notification copy, reflection reason lists, and per-space tier editing need the selected implementation journey's specification. Pre-release data rules remain active.
