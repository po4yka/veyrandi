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
Advisory exceptions require an explicit owner decision. The one accepted
exception below does not authorize another exclusion.

## Security workflows

The repository is private on a GitHub Pro account. GitHub code scanning, the
dependency review action, secret scanning, push protection, and private
vulnerability reporting are not available to it without GitHub Advanced Security
products. These products require a Team or Enterprise plan. The repository does
not use them. Dependabot alerts, security updates, and version updates remain
available.
[Advanced Security availability](https://docs.github.com/en/get-started/learning-about-github/about-github-advanced-security).

`Security` runs daily at 07:17 Asia/Tbilisi and on manual dispatch. All of its
jobs use GitHub-hosted Linux runners. Pull requests get the secret scan and the
workflow checks from `tools/check.sh` in Apple CI.

npm audit checks the whole lock without installation or package scripts.
High or Critical advisories fail the job except the specific owner-accepted
advisory below. A new high or critical advisory fails the next daily run; run `node tools/audit-npm.mjs` locally when a change edits the npm lock.
actionlint validates syntax; zizmor checks workflows, composite actions and Dependabot offline.
gitleaks scans the full Git history with the default rules and
`.gitleaks.toml`. The only allowlist entry accepts SHA-256 digests in
`skills-lock.json`. All three tools have exact mise versions. The custom
`xcode-27` runner label is registered in
`.github/actionlint.yaml`.

gitleaks replaces GitHub secret scanning after a commit exists. It does not block
a push. Before publishing new commits, use the existing committed-history scan:
`gitleaks git --no-banner --redact --exit-code 1 --config .gitleaks.toml .`.
`./tools/check.sh` already includes it; reuse a passed scan while that history
and scanner configuration remain unchanged. This does not require the other
local CI lanes for every push. The history scan does not inspect uncommitted
files. The shallow Apple CI checkout scans only the current commit. A detected secret must be revoked; removing
it from the next commit does not remove it from history.

No Swift, script, or Actions code scanning runs. zizmor covers workflow security.
CodeQL needs GitHub Code Security on private repositories, and the Xcode 27
tracer was unsupported upstream on 2026-10-06
([issue 22742](https://github.com/github/codeql/issues/22742#issuecomment-5949040893)).

Check jobs use `contents: read`. Checkout does not retain credentials.
PR jobs use `pull_request`. No privileged `pull_request_target`, personal access
token, or signing secret is required. Apple CI retains its full gate on the
Mac; see [continuous integration](ci.md#runner).

Only the two opt-in review workflows use secrets. `Claude review` uses
`ANTHROPIC_API_KEY`. It runs only for same-repository pull requests that a person
opened, so a fork or an update bot does not start it. Its job token has
`contents: read` and `pull-requests: write`, and checkout keeps no credentials.
In addition to the action's built-in file tools, Claude can use the inline
comment tool and the `gh pr diff`, `gh pr view`, and `gh pr comment` commands.
Remove the secret or the `CLAUDE_REVIEW` variable to stop it.

The opt-in `Codex review` workflow uses the `OPENAI_API_KEY` secret with the
same pull request conditions and the `CODEX_REVIEW` variable. Its review job
has only `contents: read` and runs Codex with the read-only permission profile;
a separate job with `pull-requests: write` posts the result through an
environment variable, not a template expression.

## Local checks

```sh
mise install
./tools/check.sh
node tools/audit-npm.mjs
npm exec --yes --package=renovate@44.138.0 -- renovate-config-validator --strict .github/renovate.json
```

The repository check includes actionlint, offline zizmor, and gitleaks. The npm audit
policy is a separate network check. The Renovate validator is a temporary development tool,
not an app dependency. Its local installation can use a RegExp fallback if the
optional native RE2 package is absent; verify extraction before bot activation.

## Activation and evidence

Files must reach `main` before scheduled scans and version updates run.
Publishing follows normal Git authorization. Enable Dependabot alerts and
security updates in repository Settings. They remain available after the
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

On 2026-10-06, npm audit reports four high severity entries through OpenSpec,
fast-glob, micromatch, and braces. The underlying
[GHSA-vfj7-8cjw-p6xm](https://github.com/advisories/GHSA-vfj7-8cjw-p6xm) has no
patched braces release. The raw npm audit still reports these findings.
On 2026-10-07, the owner explicitly accepted this development-tool risk and instructed the project to
wait for upstream without replacing the dependency.

`node tools/audit-npm.mjs` runs the full lock audit without installation scripts.
It accepts only the High braces advisory at the exact GHSA URL and affected
range `<=3.0.3`, plus dependent entries caused only by it. It prints an accepted-risk
warning. Every other High/Critical advisory, mixed finding, unresolved reference,
malformed report, or audit retrieval failure still fails the gate. No package
version, npm lock, app dependency, workflow permission, or scanner threshold changed.

This exception does not fix the vulnerability or establish a clean security
baseline. Remove it after a reviewed upstream fix is installed and the raw command
`npm audit --package-lock-only --ignore-scripts --audit-level=high` passes.
Review the exception when updating OpenSpec or its transitive dependencies.

On 2026-11-02, npm audit reported
[GHSA-mrhx-c7xc-m3w5](https://github.com/advisories/GHSA-mrhx-c7xc-m3w5) (High)
for zod 3.25.76 through `lsp-mcp-server` 1.1.27. The latest `lsp-mcp-server`
release still requires zod `^3.25.0`, and zod 3 has no fixed release. The owner
chose an npm override: `package.json` `overrides` makes `lsp-mcp-server` use
zod 4.6.7, the version that OpenSpec and the MCP SDK already use. The bridge
uses only zod object, enum, describe, strict, and issues; it writes its MCP
input schemas by hand. Remove the override when an `lsp-mcp-server` release
accepts zod 4. After each bridge upgrade, run `node tools/test-swift-lsp.mjs`.
