# Squash release

1. Push `dev`. Wait for [Archive dev history](../.github/workflows/archive-dev-history.yml) and verify that `origin/dev-history` contains the tip of `dev`.
2. Squash `dev` into `master`. Summarize the net changes since the last release and push `master`.
3. Confirm both trees match and `dev` hasn't advanced. Reset `dev` to `master` and push with `--force-with-lease`.
4. Wait for the archive again. Verify that both branches point to the same commit and `dev-history` contains both the old and new tips.
