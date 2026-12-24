# Dependency updates and security checks

## Update ownership

| Source | Automation | Schedule in Asia/Tbilisi |
| --- | --- | --- |
| npm manifest and lock | Dependabot | Monday, 08:00 |
| Action commit refs | Dependabot | Monday, 08:00 |
| Swift SDK in `Package.swift` | Renovate Swift | Monday, 05:00–08:59 |
| Swift test packages in `project.yml` | Renovate XcodeGen | Monday, 05:00–08:59 |
| Tools in `.mise.toml` | Renovate mise | Same Renovate window |
| mise binary versions in workflows | Renovate regex | Same Renovate window |

Version updates wait seven days after release. Dependabot cooldown does not
delay security updates. npm and Actions have separate security update groups.
Dependabot groups minor and patch version updates; major updates require separate
review. Each bot has a five-PR version limit. Renovate disables automatic merge;
no workflow merges Dependabot PRs.

Renovate enables only `swift`, `xcodegen`, `mise`, and the scoped mise-input regex manager.
It does not duplicate Dependabot's npm or Action-ref updates. Renovate creates
draft PRs because these sources need related file changes and maintainer review.
Renovate owns the Swift SDK pin in `Package.swift` and the test packages in
`project.yml`. Keep the root and workspace `Package.resolved` files in sync
for all shared dependencies. The [MCP Swift SDK](https://github.com/modelcontextprotocol/swift-sdk/tree/1.0.0)
runs in the Mac app and CLI. Its [license](https://github.com/modelcontextprotocol/swift-sdk/blob/1.0.0/LICENSE)
covers Apache-2.0 and MIT contributions. Swift System, Swift Log and Swift
Crypto use Apache-2.0. Yams uses MIT. Check the notices for the shipped
components before distribution.
The MCP target uses standard streams and the built-in silent logger. It uses
no HTTP transport, OAuth store or new protected resource.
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
- npm bot PRs do not update vendored skills or `skills-lock.json`; those checks
  must still pass.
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
Same-repository pull requests, draft or ready, use the portable source checks.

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
The repository is public. If it becomes private, CodeQL needs GitHub Code Security.
[SECURITY.md](../.github/SECURITY.md) directs reports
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
came in through a tooling dependency that the repository no longer uses, until an
upstream fix. That dependency's version 2.0.0 no longer depended on braces, and on
2026-11-13 the raw npm audit passed. The exception was removed.

On 2026-11-02, npm audit reported
[GHSA-mrhx-c7xc-m3w5](https://github.com/advisories/GHSA-mrhx-c7xc-m3w5) (High)
for zod 3.25.76 through `lsp-mcp-server` 1.1.27. The latest `lsp-mcp-server`
release still requires zod `^3.25.0`, and zod 3 has no fixed release. The owner
chose an npm override: `package.json` `overrides` makes `lsp-mcp-server` use
zod 4.6.7, the version that the MCP SDK already uses. The bridge
uses only zod object, enum, describe, strict, and issues; it writes its MCP
input schemas by hand. Remove the override when an `lsp-mcp-server` release
accepts zod 4. After each bridge upgrade, run `node tools/test-swift-lsp.mjs`.

On 2026-12-02, npm audit reported three advisories for cross-spawn 7.0.6
(Critical, Windows command injection, for example
[GHSA-ghv9-86vm-4v8m](https://github.com/advisories/GHSA-ghv9-86vm-4v8m)) and
21 advisories for tar 7.5.23 (High, for example
[GHSA-7c32-79xj-j3jp](https://github.com/advisories/GHSA-7c32-79xj-j3jp)).
A tooling dependency that the repository has since removed pinned cross-spawn 7.0.6
and `skills` 1.8.1. Each `skills` release requires tar `^7.5.22`, and tar 7 has no
fixed release. An npm override in `package.json` corrects the lock:

- `cross-spawn` 7.1.2 for all packages. It is the fixed release of the 7 line and
  in the `^7.0.5` range of the MCP SDK, the only package of the lock that needs
  cross-spawn now. Remove the override when the installed MCP SDK release pins a
  fixed version.

The tar override for `skills` went away with the dependency that brought `skills`.

## Checks

[Rules and their checks](rules.md) maps the rules of this document to these checks:
[`dependency-updates`](rules.md#repository-rules), [`exact-versions`](rules.md#repository-rules), [`tool-versions`](rules.md#repository-rules).
