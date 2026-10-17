# Artwork storage

## Scope and setup

`.gitattributes` tracks raster images, vector drawings (including SVG), design
sources and PDF exports everywhere, plus ZIP bundles below `artwork/`. Extension
matching is case-insensitive. This includes snapshot baselines and skill reference
images. HTML, JSON, prompts, Markdown, scripts and other metadata remain Git text.
Archives retain their exact bytes, including historical self-contained galleries.

Install Git LFS 3.8.0 through the repository's `.mise.toml`. For an existing clone:

```sh
mise install
git lfs install --local
git lfs pull
python3 tools/verify-artwork-lfs.py
```

For a fresh clone, install Git LFS 3.8.0 first. Use
`GIT_LFS_SKIP_SMUDGE=1 git clone <repository-url>`, enter the clone, then run the
setup commands above. This keeps filter and hook setup repository-local and
makes the payload download explicit. A GitHub source ZIP is not a substitute
for a hydrated clone; archive inclusion is a separate repository setting.

`git lfs install --local` installs repository filters and the upload hook. If
there is an existing custom pre-push hook, inspect and integrate the commands from
`git lfs update --manual`; do not overwrite that hook with `--force`. Linked
worktrees share repository configuration and hooks.

## Contribute and recover

Keep image files beside their metadata. Link them from galleries with relative
URLs, without base64 copies. Keep the directory tree when sharing offline HTML.
Update current hashes and sizes in the study/archive indexes when retained text
changes; keep recorded source hashes and sizes as provenance.
Stage only intended paths, including intentional media edits, before validation:

```sh
git add -- artwork/example.png artwork/manifest.json
python3 tools/verify-artwork-lfs.py
git diff --cached --check
git lfs status
```

The validator checks index pointers, Git attributes, working-file SHA-256 and size,
and gallery embedding. It intentionally fails on unstaged media changes; stage
wanted changes after reviewing them. Never stage unrelated work to make it pass.
After a commit, `git lfs fsck --objects --pointers HEAD` verifies committed objects.
A normal authorized push invokes the pre-push hook to upload objects before refs.
Do not disable hooks or set `lfs.allowincompletepush`.

For unresolved pointers or missing files, run `git lfs pull`. For damaged files,
preserve any intentional edits first, fetch objects with `git lfs fetch`, then
restore only the reviewed affected paths with `git lfs checkout <path>`. LFS
checkout does not overwrite modified files; do not discard changes automatically.
A quota or authentication failure is a blocker, not permission to change billing.

## Current conversion

At base `d248754122a602a54d89be9b57a60150315e3c54`, 520 managed files occupy
730,103,184 bytes. They contain 474 unique objects (658,188,706 bytes, about
628 MiB). These are measured current-tree bytes, not a provider billing estimate.
Twenty-two HTML galleries shrink from 616,310,088 to 825,416 bytes by referencing
identical existing image files. No image or archive is recompressed or deleted.

Integration with main `7e38b1eb8f9381b1668d43a3b8a3a6d0fbeacd02` also includes
the retained native iOS icon sources and exports. The combined index has 932
managed files, 1,425,484,191 file bytes, and 886 distinct LFS objects totaling
1,353,569,713 bytes (about 1.26 GiB). Its 31 tracked galleries/templates use
repository images. These measurements replace the initial tree's transfer estimate.

A six-remote-head rehearsal before publication converted 1,837 commits into
1,080 LFS objects totaling 1,892,768,260 bytes. The Git pack changed from about
1.58 GB to a 20.25 MB Git bundle, with LFS payloads stored separately. Final
branch-tip extraction can add objects; record the final inventory before upload.

The current-tree integration alone did not rewrite old commits. The authorized
full-history transfer is recorded below. Existing clones retain their old Git
objects; their working files are not replaced by the remote ref update.
GitHub LFS storage and downloads have separate quotas and charges; each changed
object version can add storage. Check the owner's actual allowance and budget
before an upload. Actions still download LFS objects. Fresh full
checkouts can each transfer about 1.26 GiB; existing LFS caches can reduce this.
No billing or source-archive setting is changed by this integration.

## Full-history transfer procedure

The owner authorized execution after a green current-tree integration on
2026-10-17. Record observed results in the change evidence; the procedure itself
does not prove that a remote update or fresh-clone validation has completed.

1. Stop repository writers for an agreed window. Inventory `git ls-remote --heads
   --tags origin`, local heads/tags, linked worktrees, unpushed commits and dirty
   files. Distinguish remote refs from local-only branches. On 2026-10-17 the local
   inventory had 1,849 reachable commits; `git lfs migrate info --everything`
   measured about 501 MB of PNG versions, 250 MB of ZIPs, 193 KB of JPEGs and
   100 KB of SVGs with the selected media filters. A separate read-only HTML
   inventory found 31 historical blobs totaling about 617 MB. The combined rounded
   candidate size is about 1.37 GB; the rehearsal must count final distinct LFS
   objects before any budget approval. This is a local-ref inventory,
   not a complete remote or final billing total. The read-only remote inventory showed
   six heads and no tags: `main`, `design/purchase-decisions-mockups`,
   `feat/app-navigation-shell`, `feature/native-overview`,
   `fix/navigation-shell-review`, and `fix/overview-native-acceptance`.
   Refresh both inventories before action.
2. Make an independent mirror backup, a `git bundle create <backup.bundle> --all`,
   a ref/OID inventory, and a copy of all LFS objects after `git lfs fetch --all`.
   A bundle alone does not contain LFS bytes or dirty/untracked work. Back up each
   worktree's uncommitted changes and untracked assets separately. Verify the bundle
   and rehearse restoration in a disposable clone. Keep the original checkout.
3. Rehearse in a separate clone from the backup, with no writable production remote.
   Materialize each reviewed remote head as a local branch in this clone; preserve
   local-only branches separately and exclude them from the publication ref list.
   Include the media patterns from `.gitattributes` and historical artwork HTML,
   including `docs/brand-research/symbol-icons/index.html`. Tracking only image
   extensions leaves hundreds of MB of old base64 HTML in ordinary Git. Use
   `git lfs migrate info --everything --include=<reviewed-pattern-list>` first.
   Then, only in that disposable clone, use `git lfs migrate import --everything
   --include=<reviewed-pattern-list> --object-map=<old-new-map.csv>`.
4. The historical HTML snapshots may be LFS objects. On every maintained branch,
   make a final ordinary commit that returns current gallery HTML to Git text,
   uses relative image files, removes HTML LFS rules, and renormalizes those exact
   paths. This keeps historical bytes retrievable without embedding large current
   payloads. Apply the LFS setup and CI hydration changes on every maintained head
   as well. Review each branch; do not assume only `main` exists.
5. Compare all old/new refs through the object map. Check decoded LFS bytes against
   original blob hashes, verify every current gallery, run `git lfs fsck`, the
   repository check gate and required Apple CI lanes, and rehearse an empty-cache
   clone. Count distinct LFS OIDs and sizes reachable from the approved publication
   refs, including historical HTML. Measure
   backup, new Git pack and LFS bytes separately. Old advertised refs, forks, pull
   request refs or server retention can keep old blobs; do not promise immediate
   server storage reclamation. Rewriting invalidates commit IDs and signatures;
   review tag signatures and re-sign only with the owner's explicit authorization.
6. Present the exact remote heads/tags with their old and proposed OIDs, measured
   storage/download cost, rollback commands, protected-branch changes (if needed),
   and maintenance window. The owner's explicit execution request authorizes the
   scoped history update, but no billing or protection change. Local-only branches must not
   become remote branches. Never use `git push --mirror` for this operation.
7. After that explicit authorization, upload all required objects with
   `git lfs push --all origin <approved-local-refs...>` from the reviewed clone.
   Supply the explicit refs: omitting them uploads objects from all local refs,
   including unpublished work. Verify object availability,
   then update only the approved refspecs in one `git push --atomic` with per-ref
   explicit `--force-with-lease=<ref>:<old-oid>`. Stop if a lease or atomic update
   fails; do not fall back to partial ref updates. Verify remote OIDs and
   run an authenticated fresh clone with no shared object cache, hydration, fsck,
   galleries, and hosted CI. Until this succeeds, do not call the migration complete.
8. Retain verified backups through acceptance. Recreate development worktrees from
   the new refs and reapply reviewed uncommitted work and local-only commits using
   the object map. Do not merge old branches back into the rewritten history.
   Do not delete or prune the owner's old worktrees or objects automatically.
   Rollback, if needed, restores only the approved ref list to the saved old OIDs
   under a new explicit approval and verified leases; it does not erase LFS billing.

## Primary references

- [Git LFS existing-file conversion and attributes](https://github.com/git-lfs/git-lfs/blob/main/docs/man/git-lfs-faq.adoc)
- [Git LFS history migration](https://github.com/git-lfs/git-lfs/blob/main/docs/man/git-lfs-migrate.adoc)
- [Git LFS repository installation and hooks](https://github.com/git-lfs/git-lfs/blob/main/docs/man/git-lfs-install.adoc)
- [GitHub Actions checkout LFS option](https://github.com/actions/checkout)
- [GitHub LFS billing](https://docs.github.com/en/billing/concepts/product-billing/git-lfs)

## Published history transfer

On 2026-10-17, the six inventoried remote heads were replaced in one atomic push
with an explicit expected old SHA for each head. No tags or private local refs
were published. The migration maps 1,850 original commits and retains 1,102 unique
LFS objects with 1,893,593,676 bytes. Payload SHA-256 checks passed.

The first published rewritten main is
`3ee7ecdcb3d8aca59627de88677969659cd775ac`. Its tree exactly matches the
locally checked integration and validation corrections. Current galleries remain
Git text with relative asset URLs; historical embedded galleries retain their
original bytes as LFS objects.

Existing worktrees were preserved. Use a fresh hydrated clone for subsequent
work, and transfer reviewed local changes explicitly. Do not merge an old-history
branch into rewritten main: that would restore the removed blob history. Keep
the verified original bundles and worktree backups until local work is recovered.

A fresh GitHub clone with an initially empty LFS cache fetched all 1,102 objects
and verified their exact sizes and SHA-256 values. Its Git pack is 32,524,190 bytes
(about 32.5 MB), compared with the original six-head pack of 1,583,162,956 bytes.
The 1.89 GB of LFS payloads are separate. Git and LFS integrity checks passed, as
did hydration of 932 managed files and validation of 31 galleries/templates.
Representative Norn, iOS-icon and symbol galleries loaded all 137 images without
errors and were visually inspected.

Hosted acceptance remains open. Security jobs did not start: GitHub reported
failed account payments or an insufficient spending limit. Apple CI stopped
during runner setup and its five-minute checkout
step before running tests. See the change evidence for exact runs and the local
full-check result; local success does not replace those hosted checks.
