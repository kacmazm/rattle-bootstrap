# Rattle bootstrap

This small public repository builds Anthropic's Rattle from official upstream source at the pinned commit below. It does not contain the RattleLab application.

- Upstream commit: `3237c1496bb7566637d2bacf51c67d8c984d4e56`
- Runner: standard GitHub-hosted `ubuntu-24.04` x64 runner
- Trigger: manual `workflow_dispatch` only
- Docker and paid runners: not used
- Output: seven-day Actions artifact with compiler, upstream notices, checksums, logs, and smoke-test status

## What the workflow proves

The upstream `bootstrap.sh` must complete, including its byte-for-byte comparison of bootstrap stages 4 and 5. The resulting compiler SHA-256 is compared with the community-reported digest for this exact upstream commit. Then the official `//tests/programs/cat` Bazel example is run; upstream documents that target as proving and running a program.

These are separate gates. A successful compiler bootstrap and hash match do not by themselves mean the `cat` proof smoke test passed. Artifacts are diagnostic records, not a release or production-ready compiler endorsement.

## Runner and disk gate

The workflow records CPU model/count, x64 architecture, AVX2, RAM, swap, disk, OS, and required tools before the expensive work. It stops unless it sees at least four CPUs, an AVX2 flag, at least 14 GB physical RAM, required tools, and 48 GiB free under `/mnt` to allow 24 GiB swap plus bootstrap workspace and margin. It does not delete preinstalled runner software to manufacture disk space. If actual capacity is insufficient, the run should fail in preflight and upload diagnostics.

The disk threshold is intentionally conservative: upstream recommends substantially more disk for its full test suite; one issue participant measured about 20 GB for a compiler build without the full suite. The successful GitHub Actions report used 24 GiB swap, but did not document a disk-cleanup procedure. We do not assume or invent one.

## Triggering manually

After this directory is pushed to a public repository named `rattle-bootstrap`, open **Actions → Build Rattle from upstream source → Run workflow**. Nothing runs on push or pull request. Public workflow logs and artifacts are visible to repository readers; do not add secrets or private application files here.

Download the artifact from the run page. On a Mac with GitHub CLI installed and authenticated, use:

```sh
gh run download RUN_ID --repo OWNER/rattle-bootstrap --name rattle-bootstrap-RUN_ID
```

Verify the downloaded compiler before using it:

```sh
cd rattle-bootstrap-RUN_ID
shasum -a 256 -c compiler.sha256
```

The expected upstream build digest is recorded in the workflow and the bootstrap log. A mismatch is a failed reproducibility check; do not use that binary.

## Create and push this repository

These commands require GitHub CLI to be installed and already authenticated on your Mac. They create a **public** repository and push only the files in this directory. They have not been run.

```sh
cd /path/to/bootstrap-repo
git init -b main
git add README.md .github/workflows/rattle-source-bootstrap.yml
git commit -m "Prepare reproducible Rattle bootstrap workflow"
gh repo create rattle-bootstrap --public --source=. --remote=origin --push
```

Review the staged file list before committing. Do not put credentials, local machine reports, or the RattleLab application in this repository.
