# Evidence

## Task 4.2: security and recovery document (2026-12-05)

Base revision `ac349f5e1` (design version 11). Documents only: `docs/architecture/security-and-recovery.md` gets the section "Device removal" (threat model, the anchor, the construction, the limits) and loses "It is not a key rotation" and the removal record text; `docs/architecture/storage-and-sync.md` gets a pointer to it. Both state that the implementation is in progress. Logs are in `.local-output/task-4.2/` of the worktree.

| Command | Exit code |
| --- | --- |
| `./tools/openspec.sh validate revoke-removed-sync-devices --strict --no-interactive` | 0 |
| `mise exec -- ./tools/lint.sh` | 0 |
| `python3 -m unittest tools.tests.test_repository_rules.RepositoryRuleTests.test_document_links` (`doc-links`) | 0 |

The rule `insecure-crypto`, which the document links, checks Swift sources only; no Swift file changed.
