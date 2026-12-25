## Session rules (owner, 25 Dec 2026)
- No background agents unless Srini asks. Do the work yourself.
- No CI watchers or polling loops. Check CI once when you need it (`gh run view <id> --log-failed`). If logs are unavailable, run only the failing test groups locally.
- Never run the full test suite locally except before a release.
- Never print server responses that can contain personal data; print status codes and IDs only.
- Every step ends when it finishes, never on a timer. If blocked more than 10 minutes, stop and report.

## Worktrees
- Worktrees go under one folder outside the repos, `~/sg-worktrees/`, at most two at a time.
- When a PR merges, remove its worktree and local branch in the same session.
- At the end of every run, `git worktree list` shows only the main checkout plus any worktree with an open PR, and every main checkout is on its default branch and clean.
- At the end of every agent session, run `scripts/worktree-status.sh` from `saaradhigo-internal-docs` and fix anything it flags.
