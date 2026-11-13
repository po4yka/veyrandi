# Evidence

## Observed boundary

Hosted run `39749935490`, saved in `.local-output/ci-39749935490-source.log`, reported three `ERR_SCRIPT_EXECUTION_TIMEOUT` failures under Node 24.22.0. Size-state and microphone-denial checks stopped at the common PRELUDE render (`[eval]:15`); device-removal stopped during initial script evaluation. Their feature actions had not run. The underlying cause is unresolved.

## Actual TDD and checks

Strict validation passed before runtime edits. Public timeout tests use temporary HTML and real Node subprocesses, without changing the literal 3000 ms deadline.

```sh
mise exec -- python3 -m unittest discover -s tools/tests -p test_mockup_vm_timeout_diagnostics.py -v
```

- RED: exit 1, 6 tests in 9.721 s, exactly two failures for absent init/run metadata after real timeouts. Log `.local-output/mockup-vm-timeout-diagnostics/red.log`, SHA256 `2c14a25daa34b93ac2ed21f013873bed7cf25486066d0e58e4c53b7898a62d2c`.
- GREEN: exit 0, 6 tests in 9.647 s. Both timeout failures keep their original code/message/nonzero status. Success, ordinary error identity, uncaught ordinary errors and unavailable diagnostic output are covered. The uncaught ordinary-run control was corrected before GREEN to require an actual runtime Error rather than a JavaScript parse failure. Log `.local-output/mockup-vm-timeout-diagnostics/green.log`, SHA256 `9e623decf201f787530d5737670a516252caf0a136eee6f01c546f16081ce9dc`.

The original three public cases passed locally after the change: exit 0, 3 tests in 2.214 s, log `.local-output/mockup-vm-timeout-diagnostics/original-three.log`:

```sh
PYTHONPATH=tools/tests mise exec -- python3 -m unittest -v \
  test_mockup_design_audit_r2_system.AccessibilitySizeStateTests.test_size_key_selects_an_accessibility_size_and_the_address_keeps_it \
  test_root_mockup_ai_voice_question.AiVoiceQuestionTests.test_denying_the_microphone_prompt_keeps_the_question_explanation \
  test_root_mockup_audit_oct14_as.AuditOct14AnalyticsSystemTests.test_removing_a_device_is_a_destructive_row_not_a_grey_value
```

`mise exec -- node --check tools/tests/mockup_runtime.cjs`, strict change validation and scoped `git diff --check` passed. The runtime has one fixed-deadline evaluation path, no retry, and no diagnostic fixture text or environment values. The full repository check remains pending. These checks qualify timeout diagnostics, not the cause or resolution of the hosted failures.
