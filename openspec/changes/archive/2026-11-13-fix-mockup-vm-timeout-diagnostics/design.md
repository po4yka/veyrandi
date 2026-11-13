# Design

## Context

`loadMockup(path)` evaluates the mockup script in a Node VM, then exposes `page.run(expression)` on the same context. Both currently use `vm.runInContext` with a fixed 3000 ms deadline. The three hosted failures happened before their feature actions: two at the common initial render and one during script initialization.

## Goals / Non-Goals

Diagnose a failing evaluation without changing acceptance. This does not fix or explain the hosted timeouts, change test scheduling, or qualify app behavior.

## Decisions

Keep both public interfaces unchanged. A private evaluator takes the expression and a closed phase (`init` or `run`). Before evaluation, record `process.hrtime.bigint()` and `process.cpuUsage()`. Only on `ERR_SCRIPT_EXECUTION_TIMEOUT`, emit one stderr line prefixed `mockup-vm-timeout ` followed by JSON containing exactly `phase`, `wall_ms`, `cpu_user_us` and `cpu_system_us`. CPU deltas describe the whole Node process, not isolated VM CPU or scheduler attribution.

Never emit expressions, fixture text, paths, environment values or error payloads in this metadata. Rethrow the same error object. If writing diagnostic output itself fails, preserve the original error. Success and ordinary errors add no diagnostic output. Keep the literal 3000 ms deadline, no retries, and original caller stack.

Public regression tests use temporary HTML files and actual Node subprocesses. Initialization and `page.run` each encounter a real infinite-loop timeout; both must remain nonzero with the original timeout code/message. Other tests cover success, ordinary error identity and ordinary uncaught errors. No simulated timeout is used as the timeout proof.

## Risks / Trade-offs

Measuring each evaluation adds two small process-clock reads. The CPU delta can include Node runtime activity. A local passing test cannot explain hosted scheduling or VM performance. Full repository validation and the original hosted checks remain separate pending gates.
