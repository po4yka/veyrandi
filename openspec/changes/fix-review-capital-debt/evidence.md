# Evidence

| issue | test | command | red | green |
| --- | --- | --- | --- | --- |
| F794 | DebtAccrualTests (4 tests) | `swift test --jobs 3 -Xswiftc -warnings-as-errors --filter 'DebtAccrualTests'` | not applicable: tests-only, pin existing behavior | 4 tests pass: two-term interest 6000/73, term gap, overlap, noncash waiver above owed interest rejected |
