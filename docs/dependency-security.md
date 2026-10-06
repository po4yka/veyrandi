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

- For Swift test packages, edit `project.yml`, run `xcodegen generate`, and resolve
  workspace packages with Xcode 27. Commit the generated project and
  `CostOfLife.xcodeproj/project.xcworkspace/xcshareddata/swiftpm/Package.resolved`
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

Do not use `npm audit fix --force`, advisory exclusions, ignored scanner
findings, or relaxed quality gates to accept an update.

## Security workflows

`Security` runs on PRs, pushes to `main`, daily at 07:17 Asia/Tbilisi, and manual
dispatch. Dependency review rejects newly introduced high and critical severity
vulnerabilities, including development packages. It uses the GitHub dependency
graph and does not comment on PRs. It imposes no new license policy; maintainers
still review licenses when dependencies change.

npm audit checks the whole lock without installation or package scripts.
Existing high or critical advisories fail the job. actionlint validates syntax;
zizmor checks workflows and Dependabot offline. Both have exact mise versions.
The preview `xcode-27` label is registered in `.github/actionlint.yaml` because
actionlint does not yet list it as a built-in hosted label.

`CodeQL` runs on PRs, pushes, manual dispatch, and Tuesday at 07:43 Asia/Tbilisi.
Linux jobs scan Actions, JavaScript/TypeScript, and Python with extended security
queries. Swift uses the existing Xcode 27 runner and a fresh unsigned Simulator
build to attempt extraction of the app and shared modules. It keeps locked
package resolution and targets ARM64. It does not boot or install on a Simulator.
As of 2026-10-06, hosted CodeQL 2.27.1 fails while running the local SwiftPM
manifest with `Bad CPU type in executable`. The CodeQL product team confirms
that its tracer does not support macOS 27 and Xcode 27 in
[issue 22742](https://github.com/github/codeql/issues/22742#issuecomment-5949040893).
Rosetta and package pre-resolution were tested and did not fix the failure.
The Swift job remains failing and visible. Sandbox checks and the Xcode 27 app
toolchain are retained. Retry Swift extraction when upstream adds support;
there is no accepted Swift CodeQL coverage yet.
[Swift build options](https://docs.github.com/en/code-security/reference/code-scanning/codeql/build-options-for-compiled-languages).

Check jobs use `contents: read`. CodeQL also uses `actions: read` and
`security-events: write` for scan results. Checkout does not retain credentials.
PR jobs use `pull_request`, including forks and Dependabot. No privileged
`pull_request_target`, personal access token, or signing secret is required.
Existing Apple CI retains its full gate.

## Local checks

```sh
mise install
./tools/check.sh
npm audit --package-lock-only --ignore-scripts --audit-level=high
npm exec --yes --package=renovate@44.138.0 -- renovate-config-validator --strict .github/renovate.json
```

The repository check includes actionlint and offline zizmor. npm audit is a
separate network check. The Renovate validator is a temporary development tool,
not an app dependency. Its local installation can use a RegExp fallback if the
optional native RE2 package is absent; verify extraction before bot activation.

## Activation and evidence

Files must reach `main` before scheduled scans and version updates run.
Publishing follows normal Git authorization. Enable Dependabot alerts and
security updates in repository Settings. Retain secret scanning and push
protection. Enable private vulnerability reporting for
[SECURITY.md](../.github/SECURITY.md).

Check whether the [Renovate App](https://github.com/apps/renovate) already has
access to this repository. If it does not, authorize only this repository and
complete onboarding. App installation grants external repository access and
needs explicit approval. Changes to an existing installation can affect other
repositories and need separate approval. No token workaround is configured. Branch
protection and required status checks are separate authority changes.

After publication, inspect the first Security, CodeQL, and Apple CI runs at the
published revision. Confirm language uploads, Xcode extractor support, the
dependency graph, and bot PRs. Local validation does not prove hosted scans or
App activation. Record URLs and observed results in the change evidence.

On 2026-10-06, the authenticated installation page confirmed that Renovate
already covers this repository through an existing installation for all
`po4yka` repositories. The owner authorized retention of that existing access.
No new App access was granted. Its first update PR remains unverified.

On 2026-10-06, npm audit reports four high severity entries through OpenSpec,
fast-glob, micromatch, and braces. The underlying
[GHSA-vfj7-8cjw-p6xm](https://github.com/advisories/GHSA-vfj7-8cjw-p6xm) has no
patched braces release. The audit remains failing until a safe upstream fix is
available and accepted. This is not a clean security baseline.
