## 1. Confirm the startup boundary

- [x] 1.1 Record the real cold-start red and exact unreturned OS await; validate this change before production edits.

## 2. Remove the unrelated startup dependency

- [x] 2.1 Retain notification injection without startup inspection and show truthful initial progress in Settings with its existing task owner.
- [x] 2.2 Update the retry fixture count/comment and DEBUG composition guard/counter for one initial Settings read without changing its assertions.

## 3. Validate the composed app

- [x] 3.1 Review the scoped production diff and run lightweight checks.

## Absorbed from bound-native-notification-readback (2026-11-02)

The duplicate change bound-native-notification-readback was merged here. Its open tasks follow.

## Final check

Owner decision (2026-11-13): the check tasks 3.2, 3.3, 5 are replaced by the one final check below. The checks that `evidence.md` already records stay valid.

- [x] Final check: run lint, the package or tool tests that cover this change, and only the affected UI test classes on one dedicated Simulator; record the commands and results in `evidence.md`.
