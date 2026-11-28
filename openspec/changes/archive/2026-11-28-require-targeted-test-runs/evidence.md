# Evidence

| Scenario | Check | Result (2026-11-28) |
| --- | --- | --- |
| Targeted run | `test_test_lanes.AdaptiveLaneCommandTests` filtered cases | pass |
| Lane without filters; bare target; full flag with a filter | `test_test_lanes.TestLaneCommandTests.test_complete_lane_needs_the_full_flag_before_device_selection`; manual `/bin/bash` 3.2.57 runs | exit 2 before the `VEYRANDI_SIMULATOR_ID` check |
| Complete lane on request | `run_lane` with `--full` after the lane (all `ipad` cases); `test_xcode_workers` with `--full ui` | pass |
| Complete and filtered runs; the two lanes split the UI bundle | existing worker and large-text cases through `--full` | pass |

Commands:

- `mise exec -- python3 -m unittest tools.tests.test_test_lanes tools.tests.test_xcode_workers`: 46 tests, OK.
- `mise exec -- python3 -m unittest tools.tests.test_agent_hooks tools.tests.test_skill_integrity tools.tests.test_skill_trigger_eval`: OK.
- `python3 tools/verify-skills.py`: exit 0.
- `./tools/openspec.sh validate require-targeted-test-runs --strict --no-interactive` and `./tools/check-specs.sh`: exit 0.

Gap: no Simulator run was needed; the change does not touch app code or the xcodebuild invocation of a filtered run.
