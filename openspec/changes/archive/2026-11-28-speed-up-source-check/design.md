## Context

`tools/check.sh` runs 30 commands in sequence. Measured on 2026-11-12 on a 14-core, 48 GB host at `a8169e4d`, the steps before `swift test` took about 11 minutes; 533 s of that was the Python tool tests with four workers. `swift test` was not timed. In CI the job holds the exclusive host lock and the machine gate, so no other heavy job shares the host. On a developer Mac, other sessions can load the host.

The first slice is done on branch `perf/faster-check-gate` (see tasks group 1). With the four-worker bound kept, its measured results are:

| Step | Before | After |
| --- | --- | --- |
| Python tool tests | 533 s | 249 s |
| Icon validator | 83 s | 4.4 s with unchanged manifests, 61 s cold |
| Artwork LFS check | 20.5 s | 1.5 s |
| `tools/lint.sh` | 37 s | 2.8 s with a warm cache |

## Goals / Non-Goals

**Goals:**

- Make the local and CI source check faster without removing a check or weakening what a check proves.
- Keep failure reports at least as clear as now: each failed check is named with its own output.

**Non-Goals:**

- Running the package tests at the same time as the source checks. The package tests keep four compiler jobs and a parallelization width of four, and they start only after all source checks pass.
- Fixing the seven Python test failures that already exist on `main`.
- Changing the machine gate, the host lock, or which checks CI runs.

## Decisions

### D1. Python runner bound: the smaller of eight and the CPU count

Earlier evidence, measured before the regex fixes: 12 workers took 266 s and 4 workers took 533 s. Peak resident memory of the Python and Chrome processes was about 13.4 GB at 8 workers and 13.6 GB at 14 workers, so memory is not the limit on the 48 GB host.

Timings measured at 8 and 14 workers after the fixes are not usable, because the host load average was 125–180 from other work. Under that load, one timing-sensitive test failed at 8 workers (`test_owned_metadata_queries_only_the_exact_group_and_keeps_child_status`).

So the bound stays fixed rather than "all CPUs". Task 2.1 measures 4, 8 and all CPUs on a quiet host and keeps 8 only if it is faster than 4 with no new failures. Otherwise the task records the result and stops; the requirement then stays at four.

Alternative considered: `os.cpu_count()` with no bound. This was rejected because it makes the load depend on the host, and load-sensitive tests already exist.

### D2. Concurrent source checks in `check.sh`, then the package tests

Three phases:

1. The tool version preconditions run in sequence, as now.
2. Every other source check starts as a background job. Each job writes its standard output and standard error to its own file under `.local-output/check/` and records its exit status. The script waits for every job. If any job failed, it prints the name and the file contents of each failed job to standard error and exits 1.
3. The package tests and the coverage export and floor run as now.

The checks are independent: each reads the tree and writes only to temporary directories or to its own `.local-output/` files. Task 3.1 confirms this for each command before the change.

Alternative considered: start the Python tests at the same time as `swift test`. This was rejected for this change. It would report a source failure only after the slower package tests and add load during the compiler jobs, and `swift test` time is not measured yet.

### D3. Reuse of unchanged artifact results (already implemented)

The icon validator stamp digest covers the script and both manifests, because every compared image is pinned by SHA-256 in them. The artwork LFS check trusts Git's stat-based index comparison; Git runs the LFS clean filter on stat-changed files and compares racily clean entries by content. One accepted limit remains: an edit that keeps a file's size, inode and timestamps the same passes. SwiftLint's cache stays enabled. A changed nested test configuration produced 6,778 new violations with a warm cache, so a configuration change invalidates the cache.

### D4. One contract for the runner bound

The four-worker requirement exists only in the unarchived `add-app-navigation-shell` delta. This change removes that requirement block from that delta and adds the new requirement here, so the two archives do not add conflicting requirements.

## Risks / Trade-offs

- More concurrent workers can expose timing-sensitive tests → keep a fixed bound of eight, measure on a quiet host, and treat a new failure as a reason to keep four.
- Concurrent output is harder to read → each job has its own log file, and only failed jobs are printed.
- A shared machine (developer Mac) has variable load → CI holds the host lock; on a developer Mac, the bound limits the extra load to eight workers.
- The LFS stat-cache trust is weaker than a full rehash for stat-identical edits → documented in `docs/ci.md`; assume-unchanged and skip-worktree entries are rejected.
