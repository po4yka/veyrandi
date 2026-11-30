## 1. Specification

- [x] 1.1 Write the delta for the eleven requirements of `life-time-display` from the code on main. Verify: `./tools/openspec.sh validate align-life-time-display-spec --strict --no-interactive` exits 0, and each earlier scenario of a changed requirement stays in the delta.
- [x] 1.2 Check each new statement against the code location that the evidence file names. Verify: the evidence file has one row for each changed requirement.

## 2. Tests

- [x] 2.1 Find why `NativeLifeTimeUnitTests/testThePurchaseCheckShowsTheLifeTimeWithNoQuestion` failed on the iPad Simulator on 2026-11-28, and correct the cause if the code or the test has one. Verify: `./tools/test-ios.sh ui VeyrandiUITests/NativeLifeTimeUnitTests/testThePurchaseCheckShowsTheLifeTimeWithNoQuestion` exits 0 on the iPad Air 11-inch (M4) Simulator.

## 3. Verification

- [x] 3.1 Run `npm run spec:check` and `git diff --check`. Verify: each exits 0.
