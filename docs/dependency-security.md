# Dependency updates and security checks

## Update ownership

| Source | Automation | Schedule in Asia/Tbilisi |
| --- | --- | --- |
| npm manifest and lock | Dependabot | Monday, 08:00 |
| Action commit refs | Dependabot | Monday, 08:00 |
| Swift test packages in `project.yml` | Renovate XcodeGen | Monday, 05:00–08:59 |
| Tools in `.mise.toml` | Renovate mise | Same Renovate window |
| mise binary versions in workflows | Renovate regex | Same Renovate window |

Version updates wait seven days after release. Dependabot cooldown does not
delay security updates. npm and Actions have separate security update groups.
Dependabot groups minor and patch version updates; major updates require separate
review. Each bot has a five-PR version limit. Renovate disables automatic merge;
no workflow merges Dependabot PRs.

Renovate enables only `xcodegen`, `mise`, and the scoped mise-input regex manager.
It does not duplicate Dependabot's npm or Action-ref updates. Renovate creates
draft PRs because these sources need related file changes and maintainer review.
No Swift Dependabot job is configured: the root `Package.swift` has only local
targets. External test packages are owned by `project.yml`.
[XcodeGen support](https://docs.renovatebot.com/modules/manager/xcodegen/),
[mise support](https://docs.renovatebot.com/modules/manager/mise/), and
[Dependabot options](https://docs.github.com/en/code-security/reference/supply-chain-security/dependabot-options-reference).

## Accept an update

Read the upstream release and diff. Keep exact versions and full Action commit
pins. Do not merge until the affected checks pass.

- For Swift test packages, edit `project.yml`, run
  `python3 tools/verify-project.py --write`, and resolve workspace packages with
  Xcode 27. Commit the generated project and
  `Veyrandi.xcodeproj/project.xcworkspace/xcshareddata/swiftpm/Package.resolved`
  with the update. Review package identities and screenshot comparisons.
- For mise tools, update explicit version assertions in `tools/check.sh`,
  `tools/lint.sh`, and `tools/analyze.sh` when relevant. Check documentation and
  generated project output. Node updates must match `package.json` engines.
- For OpenSpec, follow the integration regeneration and provenance procedure in
  [development-workflow.md](development-workflow.md). npm bot PRs do not update
  vendored skills or `skills-lock.json`; those checks must still pass.
- For the LSP bridge, check `tools/swift-lsp-dependencies.json` and the provenance
  tests. Vendored skill sources, build-server archives, Xcode versions, and
  snapshot environment profiles remain manually reviewed updates.
- For Actions, review the referenced commit and inputs. A new major release can
  change runner requirements. Keep comments aligned with the pinned release.

Do not use `npm audit fix --force` or relax quality gates to accept an update.
An advisory exception requires an explicit owner decision. No exception is active.

## Security workflows

The repository is public. Secret scanning, push protection, and private
vulnerability reporting are on. Dependabot alerts are on (2026-12-11).
Dependabot security updates are off. CodeQL default setup scans Actions,
JavaScript/TypeScript, and Python with the default query suite; GitHub owns
that analysis, and no workflow file in the repository defines it. The
repository does not use the dependency review action.
[Advanced Security availability](https://docs.github.com/en/get-started/learning-about-github/about-github-advanced-security).

`Security` runs daily at 05:07 Asia/Tbilisi, before the Apple CI nightly, and on
manual dispatch. Its Linux jobs also cover ready fork and dependency-bot PRs.
Ready same-repository changes use the portable source checks.

npm audit checks the whole lock without installation or package scripts.
Each High or Critical advisory, and an audit that cannot complete, fails the job.
A new high or critical advisory fails the next daily run. When a change edits the
npm lock, run `npm audit --package-lock-only --ignore-scripts --audit-level=high` locally.
actionlint validates syntax; zizmor checks workflows, composite actions and Dependabot offline.
gitleaks scans the full Git history with the default rules and
`.gitleaks.toml`. The allowlist covers skill digests and three exact synthetic key values in their
respective AI test files. All three tools have exact mise versions. The custom
`xcode-27` GitHub-hosted runner label is declared in
`.github/actionlint.yaml`.

gitleaks replaces GitHub secret scanning after a commit exists. It does not block
a push. Before publishing new commits, use the existing committed-history scan:
`gitleaks git --no-banner --redact --exit-code 1 --config .gitleaks.toml .`.
`./tools/check.sh` already includes it; reuse a passed scan while that history
and scanner configuration remain unchanged. This does not require the other
local CI lanes for every push. The history scan does not inspect uncommitted
files. CI scans incoming commits when it can establish the complete range. Unknown ranges use the full history. A detected secret must be revoked; removing
it from the next commit does not remove it from history.

CodeQL does not scan Swift. zizmor also covers workflow security. ruff and
shellcheck lint the Python and shell tools ([code quality](code-quality.md#python-and-shell-tools)).
CodeQL needs GitHub Code Security on private repositories. Add Swift to the
default setup only after CodeQL supports Xcode 27: its tracer was unsupported
upstream on 2026-10-06
([issue 22742](https://github.com/github/codeql/issues/22742#issuecomment-5949040893)).

Check jobs use `contents: read`. Checkout does not retain credentials.
PR jobs use `pull_request`. No privileged `pull_request_target`, personal access
token, or signing secret is required. Full Apple validation runs nightly and on manual request; see [continuous integration](ci.md#hosted-runners).

No workflow uses a secret. The repository accepts no outside pull requests, and no review workflow exists.

## Local checks

```sh
mise install
./tools/check.sh
npm audit --package-lock-only --ignore-scripts --audit-level=high
npm exec --yes --package=renovate@44.238.0 -- renovate-config-validator --strict .github/renovate.json
```

The repository check includes actionlint, offline zizmor, and gitleaks. The npm audit
is a separate network check. The Renovate validator is a temporary development tool,
not an app dependency. Its local installation can use a RegExp fallback if the
optional native RE2 package is absent; verify extraction before bot activation.

## Activation and evidence

Files must reach `main` before scheduled scans and version updates run.
Publishing follows normal Git authorization. Dependabot alerts and CodeQL
default setup are on. Enable Dependabot security updates in repository Settings.
These features remain available after the
repository becomes private. [SECURITY.md](../.github/SECURITY.md) directs reports
to a private maintainer channel.

Check whether the [Renovate App](https://github.com/apps/renovate) already has
access to this repository. If it does not, authorize only this repository and
complete onboarding. App installation grants external repository access and
needs explicit approval. Changes to an existing installation can affect other
repositories and need separate approval. No token workaround is configured. Branch
protection and required status checks are separate authority changes.

After publication, inspect the first Security and Apple CI runs at the
published revision. Confirm the dependency graph and bot PRs. Local validation does not prove hosted scans or
App activation. Record URLs and observed results in the change evidence.

On 2026-10-06, the authenticated installation page confirmed that Renovate
already covers this repository through an existing installation for all
`po4yka` repositories. The owner authorized retention of that existing access.
No new App access was granted. Its first update PR remains unverified.

On 2026-10-07, the owner accepted the braces advisory
[GHSA-vfj7-8cjw-p6xm](https://github.com/advisories/GHSA-vfj7-8cjw-p6xm), which
came in through OpenSpec, until an upstream fix. OpenSpec 2.0.0 no longer depends on braces,
and on 2026-11-13 the raw npm audit passed. The exception was removed.

On 2026-11-02, npm audit reported
[GHSA-mrhx-c7xc-m3w5](https://github.com/advisories/GHSA-mrhx-c7xc-m3w5) (High)
for zod 3.25.76 through `lsp-mcp-server` 1.1.27. The latest `lsp-mcp-server`
release still requires zod `^3.25.0`, and zod 3 has no fixed release. The owner
chose an npm override: `package.json` `overrides` makes `lsp-mcp-server` use
zod 4.6.7, the version that OpenSpec and the MCP SDK already use. The bridge
uses only zod object, enum, describe, strict, and issues; it writes its MCP
input schemas by hand. Remove the override when an `lsp-mcp-server` release
accepts zod 4. After each bridge upgrade, run `node tools/test-swift-lsp.mjs`.

On 2026-12-02, npm audit reported three advisories for cross-spawn 7.0.6
(Critical, Windows command injection, for example
[GHSA-ghv9-86vm-4v8m](https://github.com/advisories/GHSA-ghv9-86vm-4v8m)) and
21 advisories for tar 7.5.23 (High, for example
[GHSA-7c32-79xj-j3jp](https://github.com/advisories/GHSA-7c32-79xj-j3jp)).
OpenSpec 2.2.0 pins cross-spawn 7.0.6 and `skills` 1.8.1. Each `skills` release
requires tar `^7.5.22`, and tar 7 has no fixed release. Two npm overrides in
`package.json` correct the lock:

- `cross-spawn` 7.1.2 for all packages. It is the fixed release of the 7 line,
  the version that OpenSpec 2.3.0 pins, and in the `^7.0.5` range of the MCP SDK.
  Remove the override when the installed OpenSpec release pins a fixed version.
- tar 8.1.3 for `skills`. tar 8 has a new API. `skills` calls only `tar.x` with
  a file and `tar.ReadEntry`, when it downloads a skill archive.
  `node tools/test-skills-archive.mjs` runs that download: with tar 8.1.3 it
  extracts the same files as with tar 7.5.23 from a `.tgz` and a `.tar` file,
  and does not extract a symbolic link entry. The repository commands do not
  download skill archives. Remove the override when a `skills` release accepts
  tar 8. While the override stays, run the check after each OpenSpec upgrade.

## Checks

[Rules and their checks](rules.md) maps the rules of this document to these checks:
[`dependency-updates`](rules.md#repository-rules), [`exact-versions`](rules.md#repository-rules), [`tool-versions`](rules.md#repository-rules).
