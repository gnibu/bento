# Rebased branch scope

The recorded reviewed sha `<sha>` is not an ancestor of `HEAD`.

`git rev-list --merges` lists a commit in `origin/<base>..<sha>` or `origin/<base>..HEAD` → the
whole branch (range-diff skips merges).

Otherwise run `git range-diff --creation-factor=100 origin/<base> <sha> HEAD`: 100 pairs a commit
a conflict rewrote with its rebased copy (`!`) instead of listing it as dropped (`<`) and added
(`>`). The right-hand sha on `<sha>`'s line is its rebased copy, `<copy>`. Up to that line:

- **Every line is `=` (same patch, same order) or a `!` that changes only the patch's context
  lines** (the commit's own `+`/`-` lines, its `@@` hunk headings and its message unchanged:
  a changed heading means the hunk may have landed elsewhere) → a clean rebase: record
  `<copy>` now, then apply the Scope cases in `SKILL.md` to it.
- **Otherwise only `=` and `!` lines, and no `!` changes its `## Commit message ##`** → the
  rebase resolved conflicts, and only the resolution is new. Scope: `range-diff --creation-factor=100
  origin/<base> <sha> <copy>`, whose `!` entries show how each patch changed. `<reviewed>` is
  `<copy>`; commits after it follow the Scope cases once it is recorded. Focus: "This is the
  range-diff of a rebase: review only how each `!` commit's patch changed (the conflict
  resolution) against the new base commits that touch the same files: <`git log --oneline
  $(git merge-base <sha> origin/<base>)..origin/<base> -- <the ! commits' files>`>. The files
  on disk are the result." A resolution that rewrites most of what was reviewed → the whole
  branch instead.
- **Anything else** (a `<` or `>` line, a `!` with a new commit message: a commit dropped,
  added, split, squashed or reworded, which creation factor 100 may pair with an unrelated one),
  or no line for `<sha>` → the whole branch.
