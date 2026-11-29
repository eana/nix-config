---
name: ticket-task
description: Use when implementing exactly one task of a feature tracked in the tickets repo, by slug and ID (e.g. "ticket-task my-feature T03"), in a fresh session or as a subagent of ticket-run. Also the reference for the tickets repo location and the task file format used by ticket-plan and ticket-run.
compatibility: opencode
---

# Ticket Task

Implement ONE task. Stay inside that task. The files in the feature folder are the
only memory: what is not written there does not exist for the next agent.

Human-facing overview and diagram: `references/workflow.md`.

Invocation: `ticket-task <slug> <ID>`, run from the project repo.

## Locations (canonical)

- **Project repo:** the current git repo. Code, tests and ADRs live here.
- **Tickets repo:** default `eana/agent-tickets`. A line
  `Tickets repo: <org/repo | absolute path>` in the project's `AGENTS.md` overrides
  it. Resolve an `org/repo` with the `ghq-lookup` skill (find, clone if missing).
  Not found or not clonable: STOP. Never create repositories.
- **Default branch:** `git symbolic-ref --short refs/remotes/origin/HEAD` without the
  `origin/` prefix; if that fails, `main` if it exists, else `master`. Same rule for
  both repos.
- **Sync before writing:** in the tickets repo, on its default branch, run
  `git pull --ff-only` (skip if it has no upstream). Failure (divergence): STOP and
  report. Never merge, rebase or push; the user pushes.
- **Feature folder:** `<tickets repo>/<project path>/<YYYY-MM-DD>-<slug>/`. Compute
  `<project path>` by running this verbatim in the project repo; do not derive it
  yourself (`git@github.com:o/r.git` and `https://github.com/o/r` both give
  `github.com/o/r`; no origin gives `local/<dir name>`):

  ```sh
  sh -c 'u=$(git remote get-url origin 2>/dev/null) && [ -n "$u" ] &&
    printf "%s\n" "$u" | sed -E "s#^[a-z+]+://##; s#^[^@/]*@##; s#^([^/:]+):#\1/#; s#\.git\$##" ||
    echo "local/$(basename "$(git rev-parse --show-toplevel)")"'
  ```

  Find an existing feature by globbing `*-<slug>/` in `<tickets repo>/<project path>/`.
- **Commits:** every commit, in either repo, goes through the `git-commit` skill.
  The user has authorized committing directly on the default branch of the tickets
  repo; that is the permission the git-commit skill asks for, for this repo only.
  Tickets commits stage only the feature folder.

## Format (canonical)

Feature folder contents: `index.md`, `plan.md`, `spec.md` (optional), `TNN-*.md`,
`R01-review-fixes.md` (optional), `review.md` (optional), `pr.md` (at the end).

`index.md`:

```markdown
# <Feature title>

- Project: <host>/<owner>/<repo>, branch `feat/<slug>`
- Spec: spec.md | -
- Plan: plan.md
- ADR: <project-relative path> | -
- Verify: `<command>` [, `<command>`]

| ID | Title | Status | Depends on | Review point | Complexity |
|----|-------|--------|------------|--------------|------------|
| T01 | ... | open | - | no | low |
| T02 | ... | open | T01 | yes | high |
```

- Status values, nothing else: `open`, `in_progress`, `done`, `blocked`.
- Complexity values: `low` or `high`. `high` when ANY holds: `## Scope` has more
  than 3 lines; the task touches config, environment variables, external APIs,
  migrations, or code it does not create; acceptance is not a concrete test or
  command. Otherwise `low`. When unsure: `high`. The user may edit it.
- `Depends on`: comma-separated IDs or `-`.
- Ready = status `open` and every `Depends on` ID is `done`.
- `index.md` is the single source of truth for status and dependencies.

Task file `TNN-<kebab-name>.md` (or `R01-review-fixes.md`), sections in order:

```markdown
# TNN: <Title>

## Task
<plan text for this task, verbatim>

## Acceptance
<tests that must fail first and then pass, or exact verification commands>

## Scope
<one project-relative path or glob per line: the only project files this task may
change. `*` also matches `/`, so `src/*` covers the whole subtree. No spaces in paths.>

## Checkpoints

## Summary
```

Summary, when done:

```markdown
## Summary
- Why: <one or two lines>
- What: <what changed>
- Files touched: <project files>
- Verification: <command> -> <result>
- Project commit: <full sha>
```

## Procedure

0. **Load skills now:** call the skill tool for `git-commit` (and `ghq-lookup` when
   the tickets repo is given as `org/repo`) before anything else.
1. **Preconditions.** Resolve and sync the tickets repo, locate the feature folder,
   read `index.md`. In the project repo run
   `git status --porcelain --untracked-files=no`; in the tickets repo run
   `git status --porcelain -- <feature folder>`.
   - The requested task is `in_progress` and no other task is: RESUME. Uncommitted
     changes are allowed (they are this task's). Skip step 2. Look for a
     `Project commit:` line, in `## Summary` first and then in `## Checkpoints`,
     whose SHA exists (`git cat-file -e <sha>`). Found: the code is committed, go
     straight to the tickets commit in step 7. Otherwise continue from the last
     checkpoint.
   - Otherwise, any uncommitted change in either place, or any task `in_progress`:
     STOP and report. Do not clean, stash or reset anything.
   - Task not ready (status not `open`, or a dependency not `done`): STOP and report.
   - Project repo is not on the branch named in `index.md`: STOP and report.
2. **Claim.** Set the task's status to `in_progress` in `index.md`. Commit only
   that file in the tickets repo, subject `chore(tasks): start <slug> <ID>`.
3. **Read only what you need:** the task file, the matching section of `plan.md`,
   and the `## Summary` of each task it depends on. Do not read other task files,
   do not reload the whole plan or spec unless the task text is ambiguous without them.
4. **Implement** in the project repo.
   - If acceptance or a bug depends on unfamiliar external library, API, or tool
     behavior, invoke the `research` skill before guessing; save cited notes and
     checkpoint the note path.
   - TDD when a test can express the acceptance: write the failing test, run it
     and confirm it fails for the expected reason, implement the minimum, run it
     and confirm it passes.
   - **Seam first.** Name the public boundary the test observes before writing
     the test. Prefer an existing seam, and the highest one that reaches the
     behavior; the ideal number of new seams is zero. Two tests are worthless
     however green: **implementation-coupled** (mocks an internal collaborator,
     calls a private function, or asserts through a side channel - the tell is
     that it breaks on a refactor that left behavior unchanged) and
     **tautological** (the assertion recomputes the expected value the way the
     code does, e.g. `expect(add(a, b)).toBe(a + b)`; expected values come from a
     known-good literal, a worked example or the spec, never from the code).
   - **Bugfix: build the signal before the fix.** When the acceptance is a bug
     that already happens, do not start from the code. Build a tight pass/fail
     signal that is red on this bug and green on the fix, in this order: a
     failing test at the seam that reaches it; a CLI run diffed against
     known-good output; a replay of a captured request, payload or log; a
     throwaway harness that exercises only the bug's path; a bisection harness
     when it appeared between two known states. Then tighten it - faster,
     sharper assertion, deterministic (pin time, seed RNG, freeze network). A
     flaky 30-second loop is barely better than none. No signal means the bug is
     not understood: keep building it, do not guess at a fix.
   - When no test can express the acceptance (docs, config, skill text), `##
     Acceptance` must say why a test does not apply and give the exact verify
     commands. Never invent a test. Run those commands and confirm they pass.
     Never mark done on your own judgment. Copy the command and its real exit
     status into `Verification`; a command you did not run, or could not run, is
     not a pass - STOP instead.
   - If the task is unclear or contradicts the code, STOP: add a checkpoint
     describing the question, leave status `in_progress`, report.
5. **Checkpoint.** After each meaningful step (test written, test red, green,
   refactor, verification), append one short line under `## Checkpoints`:
   `- <YYYY-MM-DD HH:MM> <what happened>`. Checkpoints are committed with the task
   at the end, or with the STOP.
6. **Scope check (mandatory, before the project commit).** In the project repo,
   stage exactly the files you intend to commit: modified tracked files plus new
   files you created on purpose. Never stage generated artifacts (caches, build
   output). Then run this check verbatim from the project root, with the real task
   file path; do not judge scope yourself, the output decides:

   ```sh
   TASK_FILE=<absolute path to the task file> sh -fs <<'EOF'
   scope=$(sed -n '/^## Scope/,/^## /{/^## /d;/^[[:space:]]*$/d;p;}' "$TASK_FILE")
   { git diff HEAD --name-only; git diff --cached --name-only; } | sort -u |
   while read -r f; do
     ok=out
     for p in $scope; do case $f in $p) ok=in;; esac; done
     echo "$ok $f"
   done
   EOF
   ```

   Append a checkpoint `- <time> Scope check: <output, one line>`. Any `out` line:
   STOP, leave the changes in place, leave status `in_progress`, commit the task
   file (checkpoints) in the tickets repo, report the `out` files. Do not revert,
   do not edit `## Scope`.
7. **Finish.**
   - Project repo: one commit with the staged code. The message describes what the
     change does (for `R01`: what was fixed), never the process ("address review
     comments", "implement task T03" are wrong).
   - Immediately append a checkpoint `- <YYYY-MM-DD HH:MM> Project commit: <sha>`,
     before writing anything else, so a restart can find the commit.
   - Write `## Summary` including `Project commit: <sha>`, set status `done` in
     `index.md`, commit the feature folder in the tickets repo, subject
     `chore(tasks): done <slug> <ID>`.
   - Afterwards both clean-tree checks from step 1 must be empty; if not, STOP.

## Recovering from a STOP

The task stays `in_progress` with its changes in place. The user (or an agent they
ask) does one of:
- Fix the cause (answer the question, extend `## Scope`, fix the code), then rerun
  `ticket-task <slug> <ID>`: it resumes.
- Drop the attempt: revert the task's project changes, set status `open`, commit
  the tickets repo with `chore(tasks): reset <slug> <ID>`, rerun.
- Park it: revert the project changes, set status `blocked`, add a checkpoint with
  the reason, commit the tickets repo. `ticket-run` reports blocked tasks.

## Reply

On success reply with the `## Summary` block only. On any STOP reply with
`STOPPED: <reason>` followed by the last checkpoint and the line
`Recover: see "Recovering from a STOP" in the ticket-task skill.` No other narration.
