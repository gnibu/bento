---
name: bento-adversarial-review
description: |
  Run an adversarial code review of a diff by the other model family, then triage every
  finding against the real code. Under Claude the reviewer is `codex exec` (gpt-6.2-astra);
  under Codex it is headless `claude -p` (opus); a reviewer out of quota falls back to the
  same provider's CLI. Interactive mode (default) gets explicit human sign-off before fixing
  anything; ship mode (called by a ship flow) fixes verified findings itself and returns only
  the ones that need a human decision. Skips commits it already reviewed; a small, low-risk
  diff gets a quick review (lighter model and effort). Triggers:
  "adversarial review", "codex review", "claude review", "second opinion on my diff",
  "outside review".
---

# Adversarial review

A reviewer that assumes the code is wrong finds issues. You verify each one. The operator
decides what gets fixed; in ship mode, that means anything beyond a verified local fix.

**Repo layer first.** Read the repo's `AGENTS.md`/`CLAUDE.md` and, if it exists, the
overlay `.agents/bento/bento-adversarial-review.md` at the repo root; follow it under the
[overlay rules](../bento-learn/references/instruction-layer.md#repo-overlays-for-bento-skills).

Three phases, in order. Never merge them, never skip phase 2.

## Mode

| Mode | When | Phase 3 |
|---|---|---|
| **interactive** (default) | the user runs the review directly | present, block, fix only approved numbers |
| **ship** | only when called by a ship flow: `bento-ship`, or a repo skill that plays its role | fix verified findings, return the human-decision ones |

Phases 1 and 2 are identical in both modes.

## Scope

`<base>` is the base branch the repo's `AGENTS.md`/`CLAUDE.md` names; otherwise
`git symbolic-ref --short refs/remotes/origin/HEAD` without the `origin/` prefix. A scope the
caller or user gives explicitly is used as is. Otherwise it is the branch scope, narrowed by
the last recorded review. Every review path uses the same diff command:

| Intent | Diff command (`<SCOPE_CMD>`) |
|---|---|
| default / "review my branch" | branch scope, after the check below |
| "review my working tree" / uncommitted work | the untracked-aware command below |
| "review commit X" | `git show <sha>` |
| "commits since `<sha>`" | `git diff <sha>..HEAD` |

**Branch scope: skip what was already reviewed.** Before phase 1, read the reviewed sha from
`"$(git rev-parse --git-path adversarial-review.head)"`:

- it equals `HEAD`, or only the review's own fix commits (phase 3's exact subject) follow it,
  none large or touching auth, data or a public contract → already reviewed. Ship mode: return
  "already reviewed" with that sha and stop. Interactive: say so, and ask before running a full review.
- it is an ancestor of `HEAD` (`git merge-base --is-ancestor <sha> HEAD`) and
  `git rev-list --merges <sha>..HEAD` is empty → `git diff <sha>..HEAD`, the increment. Only
  when it rewrites most of what was reviewed (a big fix) → the whole branch instead.
- not an ancestor (rebased) → [rebased-scope.md](references/rebased-scope.md): a clean rebase
  carries the review, one with conflicts gets only its resolution reviewed.
- otherwise (missing, base merged in) → the whole branch, `git diff origin/<base>...HEAD`.

Say which case applied, the diff command and the tier before phase 1.

**Ship mode never reviews a commit twice:** when the recorded sha, or the `<reviewed>` in the
caller's "commits since `<reviewed>`", is `HEAD`, return "already reviewed" without running the
reviewer. Rerunning a reviewer that failed is not a second review. A caller's "commits since"
that rewrites most of what was reviewed gets the whole branch instead, as the branch scope does.

Uncommitted diff command, including untracked files. Its exit status is `git diff HEAD`'s; the
untracked part's is dropped, because `--no-index` exits 1 on any difference:

```bash
{ git diff HEAD && { git ls-files -o --exclude-standard -z | xargs -0 -r -n1 git diff --no-index -- /dev/null || true; }; }
```

For the branch scope, run `git fetch -q origin <base>` first. A stale base means re-reviewing
commits that already landed.

## Tier

Judge the scope's diff; a tier the caller or user gives is used as is. Unsure → deep.

- **deep**: a mistake here would be costly or hard to spot: it touches security, data,
  concurrency or what other code relies on, or it is large or spread out, or the request asks
  for more than correctness bugs.
- **quick**: small, local and easy to check by reading it.

## Phase 1 — Produce the findings

**The reviewer is always the other model family.** A different model is the point. The
models below are *(default)*.

| You are | Reviewer | Path |
|---|---|---|
| Claude | Codex `gpt-6.2-astra` | B |
| Codex (or any non-Claude model) | Claude `opus` | C |

**Reviewer out of quota → same provider.** When the reviewer's run ends with a non-zero `EXIT`
and the end of its `.log` or `.md` (`tail -n 40`; `claude -p` prints its errors to the `.md`)
says it hit a usage limit, rate limit, `429` or quota, rerun `review.py` once with your own
family's CLI as `<REVIEWER>` (`claude` under Claude, `codex` under Codex; any other host → Path
A), same scope, tier and focus. It is a fresh context, not the other family: say in the result that
the review ran on the same provider, and why. Any other reviewer failure is reported, not
swapped.

Fall back to [Path A, your own sub-agents](references/path-a.md), only if the reviewer's CLI is
missing (`command -v codex` / `command -v claude`), or out of quota and your own CLI is missing,
and say in the result that you did.

### Paths B and C — the other model family's CLI

`scripts/review.py` writes the scope's diff to a file first, so a failed diff command or an
empty scope can't pass as "no findings", then runs the reviewer on it. Run it as this one plain
command, unchanged: an `rm` on a variable in the shell call makes Claude Code ask first in
every permission mode, Bypass included. Run it in the **background**: a review takes 2–5
minutes and will blow a foreground timeout on a large diff.

```bash
python3 "<skill>/scripts/review.py" <REVIEWER> --tier <TIER> [--focus "<CUSTOM FOCUS>"] <SCOPE>
```

- `<SCOPE>`: the scope command's arguments after `git` (`diff origin/<base>...HEAD`,
  `show <sha>`, `diff <sha>..HEAD`; after `--` if one starts with `-`), or `--uncommitted` for
  the uncommitted command above.
- `<CUSTOM FOCUS>`: what the user asked to focus on; leave `--focus` out otherwise. The rest
  of the reviewer's prompt is `scripts/prompt.md`.
- `<TIER>`: `quick` or `deep`. It sets the reviewer's model, effort and prompt (`quick`:
  correctness only, `scripts/prompt-quick.md`); `--model` and `--effort` override them.

`<REVIEWER>` for **Path B — you are Claude**: `codex`. It runs `codex exec -s read-only -m
gpt-6.2-astra -c model_reasoning_effort=high -o <.md>` (quick: `gpt-6.2-sol`, `medium`) with
stdin closed (or codex waits on it forever). Plain `codex exec`, not `codex exec review`: review
mode keeps a bug-only rubric that drops reuse and convention findings. `-s read-only` keeps
Codex from touching the tree. Never relax it.

`<REVIEWER>` for **Path C — you are Codex**: `claude`. It runs `claude -p --model opus --effort
high` (quick: `sonnet`, `medium`) `--setting-sources "" --tools Read,Grep,Glob
--strict-mcp-config --no-session-persistence`, the diff on stdin.

- `--setting-sources ""` loads no hooks, plugins, output style or permission allow-list. It
  still reads the operator's auto-memory, so treat it as a second opinion, not a clean room.
- `--tools Read,Grep,Glob` with `--strict-mcp-config`: it can read the repo and nothing else.
- From a sandboxed host, request escalation: it needs network and writes to the git dir and
  `~/.claude`.

When it ends it prints the `.exit` line, then the findings. If you lost its output, or polled
instead, wait until the `.exit` file exists, then read the findings, and **only** the findings:

```bash
cat "$(git rev-parse --git-path adversarial-review.exit)" "$(git rev-parse --git-path adversarial-review.md)"
```

`EXIT=diff-failed` means the scope command failed (bad ref, missing base); the `.log` has git's
error. `EXIT=empty-diff` means the scope resolved to nothing. Either way stop and report it,
never count it as a clean review. Open the `.log` (thousands of lines of traces) only if the `.md` is empty or the
exit code is non-zero.

The paths come from `git rev-parse --git-path`, not a shell variable or `/tmp`: polling runs in
a different shell call, and parallel worktrees sharing one `/tmp` file would silently triage
each other's diffs. The git dir is per-worktree and can't be committed by a stray `git add .`.

If the reviewer's model fails with an unknown-model error, say so and ask. Don't
switch model, or to Path A, silently.

## Phase 2 — Assess each finding yourself

An adversarial reviewer is confidently wrong maybe a third of the time. Path A findings get no
benefit of the doubt for having come from you. For **every** finding:

1. Read the cited file and lines. Don't trust the quoted snippet.
2. Check what the reviewer couldn't see: the nearest `AGENTS.md`/`CLAUDE.md`, existing
   callers, tests already covering the case, whether the "bug" is deliberate.
3. Assign a verdict:

| Verdict | Meaning |
|---|---|
| **AGREE** | Real defect; you reproduced the reasoning in the code. |
| **PARTLY** | Real issue, but the diagnosis or fix is off — say what the right fix is. |
| **DISAGREE** | Not a bug. Give the specific reason (guarded upstream, intended, test exists, false premise). |
| **NEEDS INFO** | Can't tell without runtime data or a product decision. Say what you'd need. |

Downgrade the priority when the code disagrees with it: a `[P1]` you can't reproduce is not a
P1. Challenging a wrong finding is worth more than politely fixing it.

Then ask yourself: "Are these findings on changes proposed overkill?" A finding about a case
no caller or input reaches is DISAGREE (overkill). A fix bigger than its defect (a new
abstraction, option or defensive layer for a one-line problem) is PARTLY, with the smallest
fix that holds. Never overkill: security, validation at trust boundaries, data loss.

Mark an AGREE, PARTLY or NEEDS INFO finding **NEEDS HUMAN** when the fix needs a product
decision, changes a public contract (API/response shape, config schema, migration, access
rules), or is a redesign rather than a local fix. These are the operator's call in every mode.

## Phase 3 (interactive) — Present and block

One table of the findings still in play (AGREE, PARTLY, NEEDS INFO), ranked by your assessed
severity, not the reviewer's:

```
| # | Sev | Finding | file:line | Verdict | Proposed action |
```

DISAGREE findings get one closing line instead of rows: `Dismissed: #4 (guarded upstream), …`.
When the principles block has no `Report what matters` principle (terse reports off), every finding gets a row, DISAGREE included.

Then the findings you'd act on as a numbered plan, one line each. **Stop. Edit nothing.** Ask
which numbers to apply (`1,3`, `all`, `none`). Touch only the approved items; don't quietly fix
the rest "while you're in there". Report what changed and what you skipped and why.

## Phase 3 (ship) — Fix, then hand back the rest

Being called by a ship flow is standing approval to fix verified defects. It covers nothing
else.

1. Apply every **AGREE**, and every **PARTLY** with your corrected fix. Skip NEEDS HUMAN and
   NEEDS INFO; drop DISAGREE with its reason. A caller's "commits since" review is the last
   round, its fixes reviewed no more: fix there only a wrong result on input the codebase has
   or a caller reaches, wherever the code was written, or a phase 2 never-overkill case. Any
   other case (an overkill DISAGREE included), or a narrower variant of a finding the ship run already fixed, stays unfixed and
   goes back, with its reason, as `PR body`.
2. Verify each fix narrowly: the test that pins it and the checks of the touched files, never
   the full suites or end-to-end tests, which the ship flow runs once, at the end. A fix you
   can't get green is reverted and goes back as NEEDS HUMAN.
3. Commit the fixes on their own: `fix: address adversarial review findings` (exactly: the
   pre-PR review gate accepts only this subject after the recorded sha). Stage only the hunks
   you changed.
4. Return `<reviewed>` (below; after a last round, the `HEAD` after its fixes), the table
   with an `Outcome` column (`fixed` / `dropped` / `PR body` / `needs human`), and one
   one-line-answerable question per NEEDS HUMAN or NEEDS INFO finding, with the default you'd
   pick and what each answer changes ("`auth.py:40` retries forever on a 401: keep, or stop
   after 3 and surface the error? default: keep, no caller hits it today"). The caller asks
   them; don't guess and don't block.

## Record the review

Before phase 1, note `git rev-parse HEAD` as `<reviewed>`: the last commit the reviewer saw.
For a branch review, or a since-`<sha>` review whose `<sha>` was itself reviewed (the recorded
sha, or a `<reviewed>` a ship flow got back from an earlier run), record it once **no finding
is left open** — every NEEDS HUMAN / NEEDS INFO question answered or carried into the PR body —
so the next run doesn't review the same commits twice. In ship mode the ship flow records it,
once it has asked each question or set it for the PR body (`bento-ship` step 11).

```bash
echo <reviewed> > "$(git rev-parse --git-path adversarial-review.head)"
```

Record `<reviewed>` (or, after a rebase, its rebased copy: Scope), not the current `HEAD`, which
only `bento-ship` step 10 records. With open findings, delete the marker instead
(`rm -f "$(git rev-parse --git-path adversarial-review.head)"`: the path inline, never in a
variable, which makes Claude Code ask first), so an earlier review's sha can't mark these commits reviewed; a later run
re-reviews and surfaces them again rather than skipping past a pending decision. Never record
a `diff-failed` or `empty-diff` run, a failed reviewer, a working-tree or single-commit review,
or a since-`<sha>` review starting from an unreviewed commit: earlier commits would be skipped
unreviewed.

## Guardrails

- No line, no finding. A finding you can't anchor to code is dropped, not softened.
- The reviewer never writes: `-s read-only` / read-only tools only. Fixes are yours, after triage.
- Interactive mode edits nothing without an explicit list of approved numbers.
