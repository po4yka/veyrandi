# Tasks

Slice: the inverse command of Approve and its banner in Planning. Record each command and its result in `evidence.md`.

## 1. Inverse command

- [x] 1.1 Add the undo command of an approval to the occurrence commands: delete the created record and return the occurrence to pending in one prepared command, with the revision check; add application tests for success, a changed record, a changed plan, and an occurrence that had no stored entry, and verify that they pass
- [x] 1.2 Add the test of a failed save: the record and the approved occurrence stay; verify that it passes

## 2. Banner

- [x] 2.1 Show the existing undo banner after a successful Approve, with the message, Undo, Close, and one announcement; add the English and Russian strings; verify with `python3 tools/screen_text_lint.py --check`
- [x] 2.2 Show the stale-state and the failure messages in the banner; verify with a view model test
- [x] 2.3 Add one UI test: Approve, then Undo, then the occurrence is pending again; verify on the dedicated Simulator

## 3. Checks and documents

- [x] 3.1 Capture the banner on the Simulator in light and dark appearance and with hidden mode on
- [x] 3.2 Remove the "not built" notes of DESIGN.md section 5 and `docs/product-decisions.md`; verify with `git diff`
- [x] 3.3 Run `./tools/openspec.sh validate undo-planned-approval --strict --no-interactive`
