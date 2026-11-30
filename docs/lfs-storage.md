# Graphics storage

## Scope and setup

`.gitattributes` tracks raster images, vector drawings (including SVG), design sources and PDF exports everywhere. Extension matching is case-insensitive. This includes snapshot baselines and skill reference images. HTML, JSON, prompts, Markdown, scripts and other metadata remain Git text.

Install Git LFS 3.8.1 through the repository's `.mise.toml`. For an existing clone:

```sh
mise install
git lfs install --local
git lfs pull
python3 tools/verify-lfs.py
```

For a fresh clone, install Git LFS 3.8.1 first. Use `GIT_LFS_SKIP_SMUDGE=1 git clone <repository-url>`, enter the clone, then run the setup commands above. This keeps filter and hook setup repository-local and makes the payload download explicit. A GitHub source ZIP is not a substitute for a hydrated clone.

`git lfs install --local` installs repository filters and the upload hook. If there is an existing custom pre-push hook, inspect and integrate the commands from `git lfs update --manual`; do not overwrite that hook with `--force`. Linked worktrees share repository configuration and hooks.

## Contribute and recover

Stage only intended paths, including intentional media edits, before validation:

```sh
git add -- path/to/image.png
python3 tools/verify-lfs.py
git diff --cached --check
git lfs status
```

The validator checks index pointers, Git attributes, and working-file SHA-256 and size. It intentionally fails on unstaged media changes; stage wanted changes after reviewing them. Never stage unrelated work to make it pass. After a commit, `git lfs fsck --objects --pointers HEAD` verifies committed objects. A normal authorized push invokes the pre-push hook to upload objects before refs. Do not disable hooks or set `lfs.allowincompletepush`.

For unresolved pointers or missing files, run `git lfs pull`. For damaged files, preserve any intentional edits first, fetch objects with `git lfs fetch`, then restore only the reviewed affected paths with `git lfs checkout <path>`. LFS checkout does not overwrite modified files; do not discard changes automatically. A quota or authentication failure is a blocker, not permission to change billing.

GitHub LFS storage and downloads have separate quotas and charges; each changed object version can add storage. GitHub-hosted Actions still download LFS objects when a job hydrates its checkout.
