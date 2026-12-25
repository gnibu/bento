# Changelog

## Unreleased

- **Design: prove alignment on drawn pixels.** When a UI change places, aligns or spaces things,
  `bento-design` proves it at the person's screen scale (2× on a Mac), zoomed 8×, by where each
  shape's ink starts and ends, never by element boxes or a lower-scale screenshot. A guardrail
  names the two traps: a text box's uneven ascent and descent, and ink heights that differ by an
  odd number of device pixels at 2×.
- **Report: an unmerged branch is not unfinished work.** "Report what matters" gains a rule:
  asked whether a task or thread is done, the agent answers for its work (code, tests,
  decisions) and gives committing or merging as the next step at most, never as the reason the
  work isn't done. Rerun `bento-setup` to refresh a repository's `## bento` block.
- **Ship: at most two pre-PR review rounds.** After the one full review, `bento-ship` runs
  at most one more in the whole run ("commits since `<reviewed>`"), and only for new work: QA or
  security fixes, a refactor, a decision from the stop. The review's own fix commits don't
  trigger it unless one is large or touches auth, data or a public contract. When the run stops
  for decisions, that second review waits for their commits. Only the resolution of a rebase
  conflict is reviewed apart from it. In that increment `bento-adversarial-review` fixes only a
  wrong result on input the codebase has or a caller reaches (and security, trust-boundary or
  data-loss findings); any other case, or a narrower variant of a finding already fixed, goes unfixed to
  the PR body's `## Open review questions`. Ship then records `HEAD` as reviewed, so no later
  step or push reminder asks again. A heuristic change no longer chains fix-and-review
  rounds on ever narrower edge cases.
- **Ship's final run rechecks fixes fully.** After a rebase, a fix committed then also reruns
  the end-to-end tests and QA paths of what it changed, and a fix for a red test reruns the
  integration suites, not only the unit suites, and the QA paths of what it changed.
- **Ship: review once, recheck only what changed.** `bento-ship` runs the one full pre-PR
  review early, right after syncing and before QA and the checks, so its fixes no longer send
  them round again; after that it reviews only increments ("commits since `<reviewed>`"), and
  `bento-adversarial-review` reviews the whole branch again only when an increment rewrites
  most of it; in ship mode it never sends a reviewed `HEAD` back to the reviewer, and the
  reviewed sha is recorded at once (the ship flow owns the open questions), so step 12 no
  longer re-reviews the whole branch. A rebase with conflicts now gets only its resolution
  reviewed (`git range-diff --creation-factor=100`, next to the new base commits on the same
  files) instead of the whole branch; a clean rebase, or one that changed only context lines,
  still carries the review. `bento-ship`
  rebases once, at the end, and only when the base moved on this branch's files or the forge
  requires an up-to-date branch; after a rebase of an already-checked branch it reruns lint,
  types, build and unit tests, and the e2e tests and QA paths only for files the new base
  commits also touch, carrying the rest over. A fix reruns only the test that pins it and the
  scenario that showed the defect (`bento-qa` step 6, review fixes), and a change to appearance
  only (a stylesheet) gets a visual check, screenshots of the pages it styles, instead of the
  end-to-end scenarios. The rebase principle in the `AGENTS.md` block says the same. New evals:
  `review-scope-rebased-conflict`, `ship-rebase-recheck`, `ship-no-rebase`, `qa-style-only`.
- **Deterministic graders beside the LLM judge in 22 eval cases.** Where a case's outcome is a
  file, a git ref, a command or a flag in the answer (`--tier quick`, `git diff 6b19bde..HEAD`,
  a test file left unchanged, a pin test written, the wup headings), a `regex` or `file_exists`
  grader now scores it too, so a judge's split vote no longer moves the score alone.
  Judgment calls keep their `llm` grader.
- **`bento-authoring-a-skill`: describe judgment calls, don't threshold them.** A new guardrail
  says to describe what each option is for and let the agent choose, with no numeric thresholds
  or exhaustive lists.
- **Quick pre-PR review for small, low-risk diffs.** `bento-adversarial-review` picks a tier
  from the diff: `deep` (unchanged: `gpt-6.2-astra` or `opus` at `high`, full prompt) when a
  mistake would be costly or hard to spot; `quick` for a small, local change: `gpt-6.2-sol` or
  `sonnet` at `medium`, a correctness-only prompt that reads only the changed files unless a
  finding needs more, and a small UTF-8 diff on Codex's stdin. On a one-line planted bug it caught the
  bug every time in half the time (10 s vs 21 s).
  `review.py --tier quick|deep` sets these defaults and now passes `--effort` to `claude` too.
  `bento-qa`'s quick tier checks only the edge cases the diff changes. The rebased-scope rules
  and the sub-agent fallback moved to `references/`, read only when they apply.
- **`bento-authoring-a-playbook` is now `bento-authoring-a-skill`, written for a capable agent.**
  The name agents look for is "skill". It now also fires when fixing a skill, and says to state
  the rule and when it applies, leaving out reasoning the agent infers and what a script already
  enforces. `npx skills update` keeps the old copy when run with `-y` or from an agent: remove it
  with `npx skills remove bento-authoring-a-playbook -y` (add `-g` for a global install), or let
  `bento-setup`, which now removes bento skills the source no longer lists (asking first
  for a global install). Rename an overlay
  `.agents/bento/bento-authoring-a-playbook.md` to `bento-authoring-a-skill.md`.
- **Six fixes from a consumer repo's pre-PR review.**
  - `check_entries.py` only warns about an entry in a bento principle's words: it rejected the
    stricter "Never force-push, deploy, or delete data" against "Irreversible writes → confirm first".
  - `check_entries.py --diff` skips a vendored skill's `AGENTS.md` (one beside a `SKILL.md`):
    a skill update no longer fails `bento-ship`'s gate on third-party text.
  - `check_entries.py --diff` checks a symlinked pair under its `AGENTS.md` name, so the `## Docs`
    menu check runs whichever of the two the branch lists first.
  - `bento-learn` creates a nested `CLAUDE.md` like the repo's others (a symlink is fine too).
  - `bento-adversarial-review` reviews the whole branch when a rebased branch holds a merge:
    `git range-diff` skips merges, so a merge resolved differently showed as unchanged.
  - `bento-ship` and `bento-qa` count a red test as pre-existing only when it fails on the base
    with the same assertion or error.
- **A ship run stops repeating work.** A ~100-line fix in a consumer repo took hours: the same
  end-to-end scenarios ran by hand three times and then again in the merge checklist, and a
  rebase sent the whole branch back through review. Now:
  - `bento-learn`'s `sessions.py` lists a session run from another directory only when it names
    the worktree path: a branch name alone matched an agent that monitors every thread.
  - `bento-adversarial-review` treats a clean rebase as already reviewed: when `git range-diff`
    shows every reviewed commit unchanged, it reviews only the commits after them, not the whole
    branch.
  - `bento-qa` runs no baseline suite, takes a runner test that already drives a path end to end
    as that path's exercise, reruns only the fixed path after a fix, and in ship mode leaves the
    full run to the ship flow.
  - `bento-ship` runs every check and the end-to-end tests once, on the last commit (step 12),
    after a fetch that rebases first if the base moved on the branch's files (the pre-PR review
    then checks the rebase), and through the repo's local per-commit check record (a merge
    checklist) when it has one. Earlier steps run only the tests that pin the change, plus lint
    and type-check.

- **Instruction files stay lean, and bento's own block now follows its rules.** A downstream
  root `AGENTS.md` had grown to 167 lines, most of them e2e gotchas for one subfolder, because
  the checks ran only on what `bento-learn` itself added. Now:
  - `bento-ship` runs `check_entries.py --diff origin/<base>` on every `AGENTS.md`/`CLAUDE.md`
    line the branch changed, whoever wrote it; `--all <file>` checks a whole file.
  - `check_entries.py` rejects a repo entry that restates a line of the bento block the repo
    loads, says "move it to `<dir>/AGENTS.md`" for a root entry about one subfolder (unless
    every task needs it), and warns when a root `AGENTS.md`
    grows past 60 lines outside the bento block (the budget is explained in
    `instruction-layer.md`).
  - `bento-learn`'s step 3 prunes what it touches: proposing an entry for a file, it also
    proposes deleting restated, stale or duplicate entries and moving subfolder ones, and over
    budget its diff leaves the file shorter.
  - The principles block drops from about 60 lines to 40: each principle states its rule once,
    the block says a repo's own instructions override it (no more "no exceptions"), commits
    leave the do-without-asking list for "Ship through bento-ship", a new principle says never
    to edit an installed `bento-*` skill (use `.agents/bento/<skill>.md`), and the terse-reports
    answer is an HTML comment. Rerun `bento-setup` after updating to refresh the block.

- **`bento-learn` stops growing the root `AGENTS.md` with learnings that belong lower, or
  nowhere.** It drops a learning whose cause the branch's own fix removes, sends one only work
  in one subfolder needs to that folder's nearest `AGENTS.md` or README (`check_entries.py`
  now warns about such a root entry), keeps a rule every task needs at the root, and says for
  each learning why it chose that file over a cheaper one, a line `bento-ship`'s stop now
  shows as **Home**.

- **`bento-adversarial-review` falls back to the same provider when the reviewer is out of
  quota.** A Codex (or Claude) run that ends on a usage limit, rate limit or `429` is rerun once
  with your own family's CLI (`claude -p` under Claude), and the result says the review ran on
  the same provider. Path A's sub-agents stay the fallback for a missing CLI.

- **`bento-ship` runs every step, every time.** In three weeks of a downstream repo's sessions,
  QA ran in 56% of ship runs and learnings in 47%, though both were set to always. A second ship
  request in a session ran a partial flow from memory, no checklist was written, and the agent
  judged learnings unnecessary on its own. Now the skill (and the "Ship through bento-ship"
  principle) is invoked on every request, a repeat included; it starts with a todo per step and
  closes each as done or skipped with a reason; only `bento-learn` decides no learning survives,
  and on a "don't stop me" request learnings go unapplied to the PR body's `## Open learnings`
  instead of a stop. Step 12 writes a ship record (`git rev-parse --git-path bento-ship.head`),
  and the push gate reminds the agent when it is missing, names another commit, or leaves a
  step without an outcome. `BENTO_PRE_PR_REVIEW=skip` and `Pre-PR review: skip` now waive only
  the review check. Rerun `bento-setup` after updating, to refresh the principle.

- **The push gate ignores `git push` written inside a heredoc.** A Python heredoc holding the
  regex `r"git push|gh pr create"` set off the reminder; heredoc bodies are now text unless a
  shell reads them (`bash <<EOF`).

- **`bento-learn` reads a session once and keeps other accounts' sessions out.** Control Room
  moves a thread to another Claude account by copying its transcript, so `sessions.py` printed and
  counted that session twice; it now keeps the newest copy. A session run in another directory
  under a config dir other than `$CLAUDE_CONFIG_DIR` now needs to name the worktree path: a branch
  name such as `release` could pull in another company's sessions.

- **`bento-hotspots` no longer inflates nesting in later JS/TS files.** One lizard analyzer served
  every file, and its nesting extension kept state between them: a TSX file it misparses left
  scopes open, so each file read after it got a higher `nesting` (diff mode reported `1->14` on
  functions a branch never touched). Each file now gets a fresh analyzer.

- **`bento-adversarial-review` defaults to `gpt-6.2-astra` under Claude.** The Codex reviewer
  was `gpt-6-astra`; `--model` still picks another.

- **New skill: `bento-design`.** Rules for UI work. Its first: as little text as possible.
  Think twice before adding a word; cut what is left to the shortest wording.

- **`bento-learn` finds a worktree's sessions in every Claude config dir.** `sessions.py` read
  only `$CLAUDE_CONFIG_DIR/projects`, so sessions run under another config dir (`~/.claude` and
  `~/.claude-rose` on one Mac) were missed. It now also reads every `~/.claude*/projects`. Task
  notifications are left out of operator turns.

- **`bento-learn` reads Control Room chat sessions.** `claude -p` with stream-json input stores the
  operator's turn as a list of text blocks, which `sessions.py` skipped, so it found no session
  for such a thread. It now reads those turns too.
- **`bento-qa` and `bento-ship` run only the end-to-end tests a branch touches.** The full suite
  before a merge now means every unit and integration suite, plus the end-to-end tests for the
  changed pages: the repo's own selective runner when it has one, else the specs or test titles
  that open those pages. The whole end-to-end suite runs only when code every page uses changed
  or no test matches. A new `E2E:` line in the QA report, carried into the PR's test plan, names
  what ran and what did not.

- **`bento-adversarial-review` no longer asks for permission in Bypass mode.** The reviewer now
  runs through `scripts/review.py`, one plain command, instead of a shell block whose `rm` on a
  variable made Claude Code ask first in every permission mode. Same files under the git dir,
  same `EXIT=` values, same `codex exec` and `claude -p` calls; the reviewer prompt lives in
  `scripts/prompt.md`.

- **Repository icon.** A simplified bento box with a robot head at `favicon.png` gives Conductor and
  other apps a recognizable project icon at small sizes. The README keeps the full artwork.

- **New skill: `bento-until-done`.** It drives one task or ticket to a pass/fail check: one change
  at a time, a different approach when one fails, no relaxing the goal. It stops only when the
  check passes or at a dead end it writes up. A ticket ends in `bento-ship`. Unattended work
  belongs to the repo's factory.

- **`bento-qa` treats a page backend code renders as web UI.** A backend-only diff that changes
  static HTML, a template, a generated page or an email now gets a browser check with
  screenshots: the real renderer runs with fixture data, never production data or a publish.
  A rendered page with no interaction needs only a test of its output, not a browser test.

- **New Bento icon.** The README features a pixel-art bento box with a robot emblem.

- **`bento-maintain error-fix` stops closed tickets hiding live errors.** A closed ticket owns
  an issue only until the issue fires again; after that the issue is a candidate and the ticket
  a possible regression. A ticket a person canceled or declined stays owned. Each skipped
  candidate is now reported with its id and link, users and events, one fixed reason and, when
  a person must act, what to check. The worker still writes nothing to the tracker.

- **`bento-maintain` factory adoption covers error-fix follow-ups.** Adapters are told to file
  skipped `regressed_after_close` and `needs_person` candidates when tracker writes are
  authorized, on any outcome, and to keep their ownership rules to error-fix's definition.

- **`bento-multi-phase-plan` plans one PR per repository.** A change spanning several
  repositories gets one PR per repository, ordered by deploy dependency; one repository's work
  is split only when a deploy must land between its parts, never by layer.

- **`bento-learn` and `bento-adversarial-review` check for overkill.** Before proposing,
  `bento-learn` asks whether its learnings are overkill and drops or shrinks them. After
  assessing findings, the adversarial review asks the same of each finding and its fix:
  a case nothing reaches is dismissed, an oversized fix is cut to the smallest one that holds.
  Security, trust-boundary validation and data-loss findings are never overkill.

- **`bento-hotspots` diff mode shows what a branch improved.** After its findings, `--base`
  lists the functions over a limit at the base that dropped on it or are gone (deleted files
  included), and the files over 500 NLOC that shrank, with before and after numbers (`ccn 23->6 (within ccn<=10)`).
  The exit code is unchanged: 1 only on new findings.

- **`bento-refactor` checks the metrics after each step.** Step 4 runs `bento-hotspots` in diff
  mode after each reshape, which catches extracted helpers that take too many parameters.
  Step 6 shows how to compare outputs against the pre-refactor commit through a `git worktree`.

- **`bento-learn` finds sessions that built the branch from another directory.** `sessions.py`
  also lists transcripts started elsewhere (another Conductor workspace, say) that name the
  worktree's path or the branch, including its names before a `git branch -m`, under
  "other directory".

- **`/wup` follows the repo's reporting rules.** It reads `AGENTS.md` and an optional
  `.agents/bento/wup.md` overlay first; either can replace its default headings and length.

- **`bento-learn`'s docs-menu check fits repos without a `## Docs` menu.** Such a repo no
  longer gets every doc reported as missing: only the docs a proposal creates must be named
  somewhere in its `AGENTS.md`. Files git ignores (`docs/.venv/**`) never count.

- **`npx skills update` now brings new bento skills.** `bento-setup`, which agents run after
  every update, installs any bento skill missing from the install, such as `/wup`. Re-adding
  the whole package is no longer needed.

- **A rebase no longer starts `bento-ship`.** The "Ship through bento-ship" principle, `bento-ship`'s
  description and the pre-PR review gate's reminder now say a rebase is done directly: rebase,
  rerun the checks and ask before the force-push.

- **New `/wup` skill.** Names the high-level task as a 🎯 title, then reports where the work
  stands under three short headings: ✅ Done, 🤖 Next (what the agent does next) and 👉 You (what
  only you can do). It reads state and changes nothing.

- **Hotspot scans pin Lizard to 1.24.1.** Scan and diff modes avoid the TypeScript
  binding-parser crash in 1.24.2 and 1.24.3 and retain cognitive complexity support,
  which 1.24.0 lacks. Offline fallback instructions use the same verified version.

- **`bento-ship`'s stop before pushing is laid out in sections.** It opens with a verdict, then
  lists what the reviews fixed (before, now, proof) and dismissed (why), then the questions:
  learnings numbered A1, A2…, decisions B1, B2…, each with sub-bullets saying what it does,
  answered in one reply such as `A1 apply, B1 keep`. The agent waits for background checks so
  the stop is its last message, and a follow-up that changes no file goes to the PR body
  instead of the learnings.

- **Learning approvals say what you accept and why.** Each learning in `bento-ship`'s
  approval stop, and each `bento-learn` proposal, now names the file, the text it adds and
  the problem on the branch that prompted it, instead of a one-line label. Each decision names
  the code it concerns, the problem in plain words, what each answer changes and why the
  default was picked.

- **The pre-PR review gate skips branches other automation pushes.** A new ship preference,
  `Pre-PR review gate: except <glob>[, <glob>…]`, silences the gate on matching branches, so
  a factory that commits and pushes its own branches (e.g. `nightshift/*`) gets no reminder
  to use `bento-ship`. `bento-setup` proposes `except nightshift/*` when it
  finds a `.nightshift/` folder or a `nightshift-*` skill; default `all branches`.
  `bento-ship` still runs its pre-PR review on an exempt branch.

- **New principle, "Report what matters", opt-in.** Agents lead every message with the result
  and report only decisions, failures, risks and side effects; errors, failing tests,
  security warnings and destructive confirmations are never shortened. `bento-setup` asks
  once whether you want it (default on), records the answer in the principles block and keeps
  it on every update; `/bento-setup --preferences` asks again. `bento-ship`, `bento-qa`,
  `bento-adversarial-review` and `bento-hotspots` reports now drop lines for checks that
  passed as expected; with terse reports off they keep every line.

- **The principles block holds every principle whole, not just its one-line summary.**
  Codex, and Claude where `CLAUDE.md` links to `AGENTS.md`, now see the full text. A
  standalone `CLAUDE.md` gets the same block in place of the `@…/PRINCIPLES.md` import, which
  setup removes so nothing loads twice. Rerun `bento-setup` to update.

- **The pre-PR review gate works on macOS system Python.** It crashed on Python 3.9
  (`/usr/bin/python3`). It now runs on 3.9, the documented minimum for bento scripts, and a
  gate that crashes prints a visible error. Rerun `bento-setup` to update installed hooks.

- **Commit, push and PR requests go through `bento-ship`.** Its description now names terse
  requests ("commit PR", "PR", "push", "commit this") and forbids running `git commit`,
  `git push` or `gh pr create` directly; the principles block says the same. `bento-setup`
  also installs a pre-PR review gate, a Claude Code and Codex `PreToolUse` hook. It never
  blocks: on `git push` and `gh pr create` it reminds the agent to go through `bento-ship`
  unless the recorded pre-PR review covers `HEAD` (only the review's own fix commits may
  follow it). An earlier version blocked those commands and broke automation that pushes
  its own branches. The repo's `Pre-PR review: skip` preference turns it off.

- **Setup maps real tools to maintenance.** Setup discovers each repository's checks,
  documentation system, monitoring provider, advisory access, forge and tracker into a
  source-cited overlay block. It preserves manual rules and records unavailable/unverified
  capabilities instead of assuming providers or provisioning services.

- **Reusable maintenance from a person or factory.** `bento-maintain` offers code improvement,
  instruction upkeep, documentation upkeep, dependency-security repair and monitoring-driven
  fixes. Repository overlays supply local facts; factory mode returns edits, proof and an
  outcome without commits, PRs or tracker writes. QA, maintenance and ship share an evidence
  contract. Large cleanups reuse the multi-phase planner's inventory and batch checklist.
- **Learn from PR history on request.** `bento-learn --reviews` reuses Init's review collection,
  verifies feedback against current code and routes it through existing proposal/approval
  rules. `--propose-only` supports factory proposals without applying them; ordinary Learn
  and ship calls do not sweep historical reviews.

- **Shipping checks affected docs and sensitive changes.** `bento-ship` calls `bento-docs`
  before final checks for public behavior, CLI/API/config contracts or example changes, and
  `bento-cso` for auth, trust-boundary, secret, sensitive-data exposure or untrusted-input
  sink changes. Security decisions use the existing decision stop; docs/security outcomes appear in the PR and report.
  Repo overlays can customize tooling while retaining the specialist triggers and security triage.
- **Spec and planning preserve the requested scope.** Spec-only and plan-only requests stop
  at their artifact. When used as preparation for an implementation request, they continue
  the authorized work once the contract is settled, without another permission round.
- **More precise skill routing and evals.** Debugging, tuning, comparisons and large-change
  planning have clearer boundaries. All 19 skills now have behavioral cases; new workflow
  cases cover secondary duties, continuation and trivial-task exclusions, and firing checks
  identify the intended skill rather than any skill call. Playbook authoring checks for an
  existing owner before adding a competing skill.
- **Shorter handoff and fallback checklists.** `bento-checkpoint` and `bento-figure-it-out`
  retain their evidence and scope rules with fewer steps and less repeated guidance.
- **New `bento-hotspots`: measure code quality in Python, JavaScript and TypeScript.**
  `hotspots.py` (lizard, via `uv run`) ranks functions by cognitive complexity x churn and
  files by size x churn, and lists import cycles and fan-in/fan-out. The agent reads each top
  entry and marks it refactor, leave or exclude before handing targets to `bento-refactor`.
  Its diff mode (`--base`) reports only what the branch made worse: a function past a limit
  (length, cyclomatic or cognitive complexity, nesting, parameters), a file past 500 lines, or
  an import cycle a new import closed. `bento-ship` runs it while reviewing its own diff, and
  `bento-refactor` uses the scan when no target is named.
- **Scheduled refactor:** `Run /bento-hotspots in unattended mode` on a schedule opens at most one
  draft PR per run, refactoring the top function behind a test. It skips functions with a
  `hotspots` PR (closed means rejected) and the overlay's `## Leave` list. The README shows
  how to schedule it.
- **`bento-ship` puts Web UI screenshots on the ticket, not the PR.** The ticket comment
  attaches them; the PR's test plan says what each shows and points to the ticket. With no
  ticket update, they go in the PR as before.
- **`bento-learn` keeps procedures out of `AGENTS.md`.** A procedure with no doc to go in
  gets one in `docs/procedures/`, named by its task (`run-tests.md`, `release.md`), with When,
  steps and Check. The root `AGENTS.md` lists every doc in a `## Docs` menu, trigger first. A
  code-scoped gotcha with no nearby `AGENTS.md` gets a new one in that directory, with a
  `CLAUDE.md` importing it. `check_entries.py` checks every proposed `AGENTS.md`/`CLAUDE.md`: it
  rejects an entry over a line without a pointer, or over two lines, and a menu missing a doc.
- **`bento-ship` creates the missing ticket.** When the repo has a tracker and the work has
  no ticket, ship creates one titled for the whole diff and links it to the PR, instead of
  reporting "no ticket". A repo can set it to `ask` or `never`.
- **Ship preferences per repo.** `bento-setup` asks once, and records in the
  `.agents/bento/bento-ship.md` overlay: missing ticket, ticket update, tracker details (read
  from `AGENTS.md` first), QA, pre-PR review, learnings and PR reviewers. Reruns ask only new
  questions; `--yes` writes the defaults; `/bento-setup --preferences` re-asks them all.
  `bento-ship` follows them, and its report names each one that applied.
- **`bento-qa` checks the server it tests is its own.** After starting a background server,
  it confirms the process listening on the port is the one it started, so a stale server or
  another workspace's never stands in for the change.
- **Agents run `bento-setup` on their own.** The skill and the `AGENTS.md` block say it is
  idempotent, local and reviewable, so an agent runs it after `npx skills add` or `update`
  instead of asking.
- **One `.claude/skills` link.** `bento-setup` replaces per-skill links with
  `.claude/skills -> ../.agents/skills` (asking first if it holds real folders), so a skill
  added later is never invisible to Claude. `bento-init` writes repo skills to
  `.agents/skills/` and accepts that link as greenfield.
- **`CLAUDE.md -> AGENTS.md` repos** skip the principles import, which would load them twice.
- **`agents_block.py` reports `unchanged`** and skips the write when the block is identical.
- **Verify is concrete:** headless `claude -p` and `codex exec` list the `bento-*` skills,
  compared against `.agents/skills/`.

## 0.3.0 — 2026-10-13

- **`bento-qa` leaves tests behind.** After exercising a change on its real surface, it pins
  each changed behavior with an automated test it has seen fail, and bootstraps the smallest
  stack-native test runner when the repo has none (a command that runs zero tests counts as
  none). Code too hard to test gets a seam or an `untestable` finding. A ship mode scopes it to
  the branch and returns a fixed QA report.
- **Web UI QA is end to end in a real browser.** `bento-qa` clicks through every critical
  journey in a browser (the Claude in Chrome MCP under Claude when connected, else
  `agent-browser` or Playwright), screenshots each key state and checks the console. Each
  journey also gets one end-to-end browser test that reruns, and `bento-ship` puts the
  screenshots in the PR's test plan.
- **`bento-ship` runs QA** before its checks, so the checks and the pre-PR review cover the new
  tests. A zero-test suite no longer passes as green, and the PR's test plan comes from the QA
  report.
- **Tests are planned up front.** `bento-spec` criteria and `bento-multi-phase-plan` PRs name
  their tests, and `bento-init` flags a repo with no test command as a gap.

## 0.2.0 — 2026-10-13

First versioned release since 0.1.1. It also carries the npx-skills install and `bento-*`
names (#26) and `bento-adversarial-review` (#28).

- **Repo overlays.** Every bento skill reads `AGENTS.md`/`CLAUDE.md`, then its overlay
  `.agents/bento/<skill-name>.md` if the repo has one. Overlays add rules and may replace steps
  marked *(default)*; they never relax a guardrail. `bento-learn` routes repo-specific
  learnings about a bento skill there; `bento-setup` never creates or deletes them.
- **`bento-adversarial-review` picks its own scope.** It skips a branch already reviewed at
  `HEAD`, reviews only the commits since the last review when history allows, and returns the
  reviewed sha in ship mode. An explicit scope still wins.
- **`bento-ship` holds the whole PR flow**, so a repo needs no PR skill of its own: commit
  first, one PR per ticket, stale-base detection, a single `ACTION REQUIRED` stop for
  learnings and decisions, push recovery, PR title and body rules, ticket comment and status
  with a re-check, and a report naming the pre-PR review (local) and the PR's reviewers.
