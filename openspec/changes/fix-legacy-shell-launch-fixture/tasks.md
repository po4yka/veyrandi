## 1. Define the bounded fixture contract

- [x] 1.1 Record the observed launch failures and validate the accepted-shell fixture specification before Swift edits.

## 2. Establish the accepted shell

- [x] 2.1 Add the distinct isolated native-setup helper and use it in both launch tests without changing their assertions or the raw helper.

## 3. Validate the real launch journeys

- [x] 3.1 Run both launch scenarios on the released dedicated Simulator and inspect their runtime evidence.

## 4. Draft current navigation-route coverage

- [x] 4.1 Adapt the five navigation fixtures to accepted setup and current native context/root content while retaining every navigation, rotation, alert, and toolbar assertion.
- [x] 4.2 Run and inspect the five adapted navigation cases after the startup boundary is resolved; record the actual result.

## 5. Retain privacy coverage with accepted setup

- [x] 5.1 Integrate the separately owned six privacy-case fixture adaptation with every existing assertion and helper intact.
- [x] 5.2 Run and inspect the joint 13-case launch/navigation/privacy validation after startup is resolved; record all results without skips or removed assertions.

## Dropped checks

Owner decision (2026-11-13): the final check task 3.2 is removed and not run. The checks that `evidence.md` already records stay valid; this change makes no claim beyond them.
