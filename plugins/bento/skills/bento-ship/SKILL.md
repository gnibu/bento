---
name: bento-ship
description: |
  Land a change safely: sync base, update affected docs, QA, audit sensitive changes, verify,
  review the diff (self + a pre-PR review by the other model family), then commit/push/PR and update the
  ticket. Use for ANY request to commit, push, or open/update a PR; never run git commit /
  git push / gh pr create directly. Triggers: "ship it", "land this", "commit PR", "PR",
  "make a PR", "open a PR", "create a PR", "commit this", "commit and push", "push",
  "ready to merge". Invoke it on every such request, also when bento-ship already ran earlier
  in this session: a copy loaded earlier does not count. Not for a rebase: rebase directly and
  ask before force-pushing.
---

# Ship

Take work from "done on my machine" to a reviewable PR, git/file-only so it runs the same
under any agent. Consolidates commit + PR + ticket into one flow. Nothing lands without tests
for the behavior it changes, the repo's own checks, your own diff review, and a pre-PR review
by the other model family.

**Repo layer first.** Read the repo's `AGENTS.md`/`CLAUDE.md` and, if it exists, the
overlay `.agents/bento/bento-ship.md` at the repo root; follow it under the
[overlay rules](../bento-learn/references/instruction-layer.md#repo-overlays-for-bento-skills).

`AGENTS.md` names the facts this flow reads: the base branch (`<base>`), the forge, the tracker
and its review status. No forge named → infer it from the `origin` URL. Those rules are
capability, not authorization. An overlay may replace only the steps marked *(default)*.

In every message, call the adversarial review the "pre-PR review (local)", never just "review".

## Preferences

`bento-setup` asks each repo these questions once and records the answers in the overlay's
`## Ship preferences` block (between `<!-- bento:preferences:start -->` and `:end -->`); the
user changes them with `/bento-setup --preferences`. Each one sets the *(default)* behaviour of
the step it names. What the user asks in this run wins, then the recorded answer, then the
default (listed first). No preference relaxes a guardrail.

| Preference | Values | Step |
|---|---|---|
| `Missing ticket` | `create` / `ask` / `never` | 2 |
| `Ticket update` (PR comment + review status) | `yes` / `no` | 14 |
| `Tracker` | tracker, team or project, review status | 2, 14 |
| `QA` | `always` / `ask` / `skip` | 6 |
| `Pre-PR review` | `always` / `skip` | 10 |
| `Pre-PR review gate` | `all branches` / `except <glob>[, <glob>…]` | 12 |
| `Learnings` | `yes` / `no` | 4 |
| `PR reviewers` | `none` / names | 13, 15 |

`Tracker` fills in what `AGENTS.md` doesn't name; where both name a value, `AGENTS.md` wins.
`Pre-PR review gate` names branches other automation pushes, e.g.
`- Pre-PR review gate: except nightshift/*`.

## Steps (paste as todos)

**Before step 1, write the checklist** with the host's todo tool (`TaskCreate` or `TodoWrite` in
Claude Code, `update_plan` in Codex; none → a list in your message): one todo per step below, on every run,
a repeat in the same session included. Close each one as done, or as skipped with its reason:
the user's request, a repo preference, or its condition not met (`docs: skipped, internal-only
change`). Your own sense that a step adds nothing is not a reason. A step whose skill finds
nothing to do (bento-learn: no learning survives) is done, not skipped.

**Order: 1–3, 10, 4–9, 11–15.** The full pre-PR review runs on the code as written, before QA
and the checks, so its fixes don't send them round again. After it, every check reruns only
for what changed: a fix reruns the unit or integration test that pins it (a defect a QA
scenario showed: also that scenario, inside QA); the full suites and every other end-to-end
test run once, in step 12.

1. **Commit the task's work first.** Uncommitted task changes → commit them now; every step
   after reads `HEAD` only.
2. **One PR per ticket.** Find the ticket (in context, the id in the branch name, or the body
   of this branch's open PR, where a ticket created by an earlier run sits). If an open
   PR for it exists on any branch, this work goes there: note that PR's branch as the push
   target for step 12 (it can't take this work → stop and ask). No tracker → skip, and say
   so in step 15.
   **No ticket** *(default: `Missing ticket`)*, when this run will open a PR:
   - `create`: create one in the tracker (team or project from `Tracker`; still unknown with
     several to choose from → ask once) titled to cover the whole diff, and reference its id
     in the PR body at step 13 (e.g. `Fixes TT-150`) so the tracker links the two. The
     recorded answer, or this default when none is recorded, is the user's lasting
     authorization for this write.
   - `ask`: propose that title and wait for a yes before creating it.
   - `never`: no ticket and no offer to create one; skip step 14.

   Never skip a missing ticket silently; step 15 reports what happened.
3. **Sync with the current base.** `git fetch origin <base>`, and always compare against
   `origin/<base>`, never a local base branch. If `git log origin/<base>..HEAD` lists commits
   you didn't write, the branch was rebased onto a stale base and may carry copies of merged
   PRs. Rebuild it on `origin/<base>` with only this task's commits when each foreign commit
   already landed (`-` in `git cherry -v origin/<base>`, or its PR is merged); otherwise stop
   and ask, since it may be a collaborator's or a dependency's work. Don't merge or rebase
   `origin/<base>` in here: step 12 rebases once, at the end, and only when it must.
4. **Capture learnings** *(default: `Learnings`; `no` → skip)*. Run `/bento-learn` on every session of this worktree's branch (Claude
   and Codex) and the full branch diff, on every run: only bento-learn decides that nothing
   survives, never your own read of the branch ("this PR is the learning", "already
   documented"). Hold its repo-specific (L2) proposals for step 11. Report generic (L1)
   proposals separately for a bento PR; never edit the installed `bento-*` skills for them.
   Nothing survives → move on. Skip only for `Learnings: no`, the user's request, or a missing
   `bento-learn`.
5. **Docs, version + changelog** *(default)*. Public behavior, CLI flags, API/config contracts
   or usage examples changed → run `/bento-docs` against the branch diff before final checks.
   It updates affected docs and release notes and verifies examples against the implementation.
   An internal-only change needs no docs pass. Bump the version and add a changelog entry in
   the repo's convention, if it has them; don't duplicate notes the docs pass already wrote.
   Keep the docs outcome for the report; a missing skill is an explicit verification gap.
6. **QA** *(default: `QA`; `ask` → ask first, `skip` → skip)*. Run `/bento-qa` in ship mode. It exercises the branch's changed behavior on its real
   surface, pins each behavior with a test (bootstrapping a test system if the repo has none),
   fixes verified defects, commits its work, and returns a QA report. Keep the report for the
   PR's test plan; its questions go to step 11. Also skip if the user says "skip QA" or the
   skill isn't installed. Say so in step 15.
7. **Security, then the repo's own checks** *(default)*. Inspect the branch diff, including
   QA fixes: changes to auth/permissions, trust boundaries, secret handling or sensitive data
   exposure, or untrusted input reaching queries, shells, file paths or templates → run
   `/bento-cso` before final checks; its fixes are new work for step 10's one increment. Routine internal changes need no
   security pass. This is independent of the QA and pre-PR review preferences.
   Triage its evidenced findings against the code: fix verified local defects and add regression
   tests; unresolved product/public-contract decisions and uncertain findings go to step 11's
   existing decision stop. Leave an undecided policy unimplemented until that decision is
   answered; never apply a policy while also listing it as an open question.
   No separate approval gate to run either specialist. Keep the audit
   scope and unresolved findings for the PR; a missing skill is an explicit verification gap.
   Recheck affected docs after QA, security and pre-PR review fixes. Run the unit and integration tests that pin the
   change, plus lint and type-check (discover them from the repo, don't assume); no end-to-end
   test, even one QA just added. The full run, every check and the end-to-end tests, is once,
   on the last commit (step 12); later steps that rerun step 7 rerun only this. The branch changed an `AGENTS.md`
   or `CLAUDE.md`, whoever edited it → also run
   `python3 "<this skill's dir>/../bento-learn/scripts/check_entries.py" --diff origin/<base>`:
   re-route each entry it rejects as `bento-learn` step 2 says, and move each one a `warning:`
   places under a subfolder to the `AGENTS.md` it names, unless every task needs it. Fix failures. Green is the gate;
   "it compiles" is not, and neither is a suite that runs zero tests. The diff changes behavior
   and no test covers it (an appearance-only change: QA's screenshots) → back to step 6; QA was skipped → stop and ask.
8. **Review your own diff.** Read `git diff origin/<base>...HEAD` and the staged and unstaged
   diffs. Check: scope matches the task (no stray files, no debug code, no secrets), and every
   change is intended. Then run `bento-hotspots` in diff mode against `origin/<base>` and
   handle each finding as it says (skip if it isn't installed); if that changes code, rerun
   step 7.
9. **Commit** what steps 5–8 changed, in conventional style, one logical change per commit. If
   a commit hook reformats files, re-stage, rerun steps 7–8 on them, and retry.
10. **Pre-PR review (local)** *(default: `Pre-PR review`; `skip` → skip)*. One full review
    per run, early: right after step 3. Run `/bento-adversarial-review` in ship mode in the
    background, do steps 4–5 while it runs, and finish its triage and fixes before step 6. It
    picks its own scope (a branch it already reviewed returns "already reviewed"), commits
    verified fixes, and returns the reviewed sha `<reviewed>` and any questions; carry the
    questions to step 11. After it, at most one increment in the whole run, and only for new
    work since `<reviewed>`: QA or security fixes, a refactor, a decision from the stop. The
    review's own fix commits count only when one is large or touches auth, data or a public
    contract; docs and learnings never do. Otherwise your own diff read and the test pinning
    each fix cover them. Run it once step 9 is done, or after step 11's commits when that step
    will stop, with the explicit scope "commits since `<reviewed>`". It fixes only a wrong
    result on input the codebase has or a caller reaches, or a security, trust-boundary or
    data-loss defect; its fixes get the docs and security rechecks their surface needs (steps
    5 and 7). Its `PR body` findings go under `## Open review questions` (no PR this run: in
    the report), without a stop; its questions go to step 11. Past the stop, every review's
    questions go to the PR body too.
    Record `HEAD` (as the skill shows) at the end of step 11, once each question is answered or
    set for the PR body, so the scope check and gate don't ask again for commits this step
    exempts. Step 12 commits or rebases → record it again, after the review that is due there,
    never before. The skill reviews the whole branch again only when an
    increment rewrites most of it, and never reviews a commit twice. Also skip if the user says
    "skip adversarial review" or the skill isn't installed.
11. **The single stop before pushing** — only if there are L2 learnings to approve, or QA,
    security or pre-PR review questions to answer. The user asked not to be stopped ("ship and
    merge", an unattended run) → learnings alone never stop: list each L2 proposal, unapplied,
    under `## Open learnings` in the PR body (no PR this run: in the report), so running step 4
    never costs a stop. Wait for any background check first: the
    stop is your last message, and one that ends after it means writing the whole stop again.
    Show each learning's diff, then end with this, leaving out empty sections:

    > **Ready to push: waiting on your reply below.** <what QA and the reviews found, in one
    > line>. Nothing is pushed yet.
    >
    > **Fixed** (`<sha>`)
    > - **<what was wrong>**
    >   - Before: <old behavior>. Now: <new behavior>.
    >   - Proof: <the test or run that shows it>
    >
    > **Dismissed**
    > - **<the finding>**
    >   - Why: <the evidence, and what changing it would break>
    >
    > **ACTION REQUIRED**: reply in one line, e.g. `A1 apply, B1 <answer>`. An unanswered
    > learning is not applied; an unanswered decision keeps its default.
    >
    > **Learnings**
    > - **A1. `<file>`, <section>**
    >   - Adds: "<the new text, verbatim or its first line>"
    >   - Why: <what went wrong on this branch, in plain words>
    >   - Home: <why this file, not a cheaper one: the code, a README, a nested AGENTS.md>
    >
    > **Decisions**
    > - **B1. `<file:line>`: <the problem, in plain words>**
    >   - **<answer>** (default, because <reason>): <what it does>
    >   - **<other answer>**: <what it would change>

    Write it as Markdown, never inside a code block: a code block renders each entry on one
    unwrapped line. A learning changes a file; a follow-up that changes none goes under
    `## Open review questions` in the PR body, not in the list. Rewrite each question QA, the
    security audit or the pre-PR review returned into this form, keeping its default and
    reason, and reading the code when the question alone doesn't say what is at stake: a
    reader who did not watch the review must know what each answer does without opening the
    diff.

    After the reply, commit approved learnings on their own and each decision as its own
    verified commit. Recheck affected docs and rerun the security audit if those commits change
    its surface; rerun the repo's checks. Then run step 10's increment if step 10 wasn't skipped, it is due and it hasn't run. Never stop a second
    time: new questions from the security audit or pre-PR review, and every skipped decision
    with its default, go under
    `## Open review questions` in the PR body.
12. **Final run, then push.** Every run, a commit request included: `git fetch origin <base>`.
    Rebase onto it only when it moved on files this branch touches (`git diff --name-only
    HEAD...origin/<base>` shares a file with `git diff --name-only origin/<base>...HEAD`), or
    the forge won't merge an out-of-date branch (GitHub: the base's protection requires
    up-to-date branches); otherwise the branch merges as it is. Rebase once, now, before the
    final run, then rerun the pre-PR review on its own scope unless step 10 was skipped: a
    clean rebase carries the review, one with conflicts gets only its resolution reviewed (once,
    apart from step 10's increment).
    **A branch whose checks already passed on its pre-rebase tip** (a ship record or merge
    checklist naming that exact sha) reruns lint, type-check, build and the unit and integration
    suites, and the end-to-end tests and QA paths only where the new base commits touch this
    branch's files or code its pages share (layout, routing, auth, the e2e harness: `bento-qa`
    step 7's selection; a visual check for a stylesheet), never because the repo's selective
    runner picks this branch's own specs, plus those of what a fix committed after the rebase
    changed; the other results carry over, each recorded with why (Control Room: `check_off`
    with `from`). Otherwise run every check once on this commit: the full suites, lint, type-check, build, and
    end-to-end tests chosen as in `bento-qa` step 7 on the final diff (QA's `E2E:` line, unless
    later commits reached other pages or shared code). The repo keeps a local per-commit
    record (a merge checklist) → run them through it, so the merge reuses them. A red test the
    branch doesn't touch → rerun it on `origin/<base>`: red there with the same failure is pre-existing, report
    it rather than fix it here. Red otherwise → fix and commit, run step 10's increment on
    the fix if step 10 wasn't skipped and it hasn't run, then rerun lint, type-check,
    build, the unit and integration suites, the tests that were red, every check the failure kept from
    finishing and the end-to-end tests and QA paths of what the fix changed: the ship record names the commit the final run passed on. The forge's own checks are read after the push.
    Push only when the user asked for a push or a PR; a commit request is neither.
    First write the ship record for `HEAD`, one line per checklist step named below, each
    `done` or `skipped (<reason>)` as its todo was closed:

    ```bash
    { git rev-parse HEAD; printf '%s\n' 'ticket: done' 'sync: done' 'learn: done' \
        'docs: skipped (internal-only change)' 'qa: done' 'security: skipped (no sensitive surface)' \
        'checks: done' 'self-review: done' 'hotspots: done' 'pre-pr-review: done'
    } > "$(git rev-parse --git-path bento-ship.head)"
    ```

    The steps are `ticket` (2), `sync` (3), `learn` (4), `docs` (5), `qa` (6), `security` (7),
    `checks` (7 and 12), `self-review` and `hotspots` (8), `pre-pr-review` (10).
    `bento-setup`'s pre-PR review gate reminds the agent, without blocking, on `git push` and
    `gh pr create` without a ship record of `HEAD` with an outcome for every step, or unless
    the review's recorded sha is `HEAD` or only its own fix commits follow it: record `HEAD` first, as step 10 says. Pre-PR review skipped in
    this run (user request, or the skill isn't installed) → prefix both commands with
    `BENTO_PRE_PR_REVIEW=skip`. The gate stays silent on a `Pre-PR review gate: except`
    branch, but this flow still runs step 10 there: the exemption is for other flows, not a
    way to skip the review.
    `git push -u origin HEAD`, or `HEAD:<branch>` for step 2's PR branch. An SSH push fails →
    retry through the forge CLI's auth. Rejected as non-fast-forward → fetch, then
    `git cherry -v HEAD origin/<branch>`: every remote-only commit marked `-` (it has a local
    equivalent) and `git log --merges HEAD..origin/<branch>` empty (`git cherry` skips merges)
    → `git push --force-with-lease`; otherwise stop and ask.
13. **Open the PR** against `<base>` with the forge's CLI. Step 2 found one → update its title
    and body to match the whole diff instead. Title: covers
    the whole diff, not the branch name, the ticket title or the last commit; under 70
    characters; a conventional prefix only if every change fits one scope. Body *(default)*:
    `## Summary`, `## Test plan`, and `## Open review questions` and `## Open learnings` (step
    11) when there are any. Follow the
    [shared evidence contract](../bento-qa/references/proof.md) when presenting artifacts. The test
    plan comes from the QA report: tests added, paths exercised with their evidence, the
    end-to-end tests run and what did not run, and every untested behavior with its reason. Include docs/security outcomes and verification gaps;
    unresolved security decisions join `## Open review questions`. Web UI: say what each
    screenshot shows and that it is on
    the ticket (step 14); if step 14 skips the ticket, embed them when the forge CLI can upload
    images, else list each one's path. Reviewers *(default:
    `PR reviewers`)*: request each named one (`gh pr create --reviewer <name>`).
14. **Update the ticket** *(default: `Ticket update`; `no` → skip)*. Comment the PR link and 1–3 bullets on what the PR
    actually does, with the Web UI screenshots attached (tracker file upload; it can't or fails
    → edit the PR body to step 13's no-ticket fallback), then move the ticket to the repo's
    review status. Re-fetch the status
    afterwards; forge-to-tracker automations often move it back, so set it again if they did.
    Use the tracker's MCP server if one is connected, else its CLI; neither → say so, never
    skip silently.
15. **Report.** The PR URL, then a line only for what the user acts on; the PR body holds
    the full record, so a step that passed as expected gets no line:
    - outward side effects: `Ticket: <outcome>` (created, updated or skipped, and why) and
      `PR reviewers: <names>`;
    - each checklist step closed as skipped, one line with its reason, e.g. `QA: skipped,
      docs-only change` or `Learnings: skipped, bento-learn isn't installed`; `Docs` and
      `Security` skipped because their condition wasn't met get no line;
    - each of `QA`, `Docs`, `Security`, `Pre-PR review (local)` and CI that failed or left an
      open question, and `Learnings: <n> open in the PR body` when step 11 put them there.

    When the principles block has no `Report what matters` principle (terse reports off), report a line for every step instead: `Ticket`, `QA` (with tests added),
    `Docs`, `Security`, `Pre-PR review (local)`, `PR reviewers` and CI.

    Each line a preference decided names its source: `(repo preference)`, `(default)` or
    `(your request)`, e.g. `Ticket: created TT-150 (repo preference)`.

## Guardrails

- Overlays may replace documentation/version tooling and repo check commands in steps 5
  and 7, never their conditional docs/security triggers or security triage rules.
- No push, PR or merge without the user's explicit request, and never merge. Force-push only
  with `--force-with-lease` under step 12's `git cherry` rule. No overlay, preference or repo
  file relaxes this.
- One change per PR. If the diff spans unrelated concerns, split it.
- Don't invent version/changelog machinery a repo doesn't have. A test runner is the one
  exception: `bento-qa` bootstraps it when the repo has none.
