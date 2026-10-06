# Tasks

## 1. Update configuration

- [x] 1.1 Add scoped Dependabot and Renovate configurations; validate their schema
  and confirm the managers do not overlap. Document update review requirements.

## 2. Security scans

- [x] 2.1 Add pinned security workflows and workflow validators; verify actionlint
  and zizmor pass and reject invalid or unsafe fixture workflows.
- [x] 2.2 Document local checks, hosted scan coverage, and activation steps;
  confirm references and inspect workflow permissions.

## 3. Integration evidence

- [x] 3.1 Run strict OpenSpec validation, the repository check, npm audit, and diff
  checks; record observed results and TDD applicability in evidence.md.
- [x] 3.2 Enable requested Dependabot alerts and security updates, read back their
  state, and record remaining publication and Renovate installation requirements.
- [ ] 3.3 Confirm successful hosted Swift extraction after upstream CodeQL adds
  Xcode 27 support. Blocked by upstream issue 22742; see evidence.md. Keep this
  change active until this coverage check passes.
