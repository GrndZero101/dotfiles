# Git: branches, plan commits, merging plans, renumbering

## A branch per task

Where the project works a branch per task, `tp next --start --brief --branch` (or
`tp start ID --branch`) cuts it from a clean tree before claiming the task, named by
`branch_template`. `{type}` in it is `fix` for a bug, `chore` for a chore, `feat` otherwise, or
the task's `meta.type`: `tp edit ID --meta type=docs` before starting. `tp preflight` checks the
preconditions (a clean tree, not on main, the project's own checks) before you begin.

## Plan commits

The task's state in `.plan/` must reach the branch's merge with the work. Three ways to close:

- **`tp done ID --fold-plan`**, the default: it amends HEAD, the work commit, to carry `.plan/`,
  message unchanged, so a task is one commit; its output names `folded_into`. Before running verify
  it refuses with `E_USAGE` and the reason, changing nothing, unless git tracks `.plan/`, HEAD's
  message carries the task's trailer, HEAD is on no remote-tracking ref and not reachable from
  `main_ref`, and nothing is staged. It cannot be combined with `--commit`, `--commit-head` or
  `--commit-plan`. The task's `commit` stays empty, since a commit cannot hold its own id; the
  trailer finds the work, as after a squash merge. If the amend fails, a hook for instance, the task
  stays done, `.plan/` stays staged, and `tp done` warns `plan-uncommitted`: fix the cause, then
  `git commit --amend --no-edit`.
- **`tp done ID --commit-head --commit-plan`**, when the work commit is pushed or `--fold-plan`
  refuses: it records HEAD as the task's commit, then commits `.plan/` alone (`plan_commit` in its
  output), so the merge carries the task's state.
- **Neither**: `tp done` warns `plan-uncommitted`, and `.plan/` must be committed before the
  branch merges.

A milestone or a checkpoint has no work commit, so `--fold-plan` refuses it: close a milestone
with `tp done M-ID --commit-plan`.

## Merging plans

`tp init` installs a git merge driver for `.plan/tasks.jsonl` and `.plan/events.jsonl`
(`tp merge-file`): two lines in `.gitattributes`, which is committed, and the driver in the
clone's git configuration, which is not. With it, two branches that both changed the plan merge
field by field instead of conflicting. A clone that lacks the driver merges `.plan/` as text and
conflicts: `tp check` warns `merge-driver-missing`, and the session brief says so. Run `tp init`
once in that clone; on an existing store it changes nothing else.

Ids are allocated per clone, so the worktrees and branches of one clone never hand out the same
id. Two clones can: when both added a task under one id, the driver exits 1 and names the ids.
Run `tp renumber ID` on the incoming branch, commit, and merge again. It gives the task the next
free id and rewrites every reference to it in the store; a note on the task records the old id.
Commit trailers already written keep the old id, and another project's `waits_on` naming it must
be changed in that project. After a merge, `tp check` reports a dangling dependency or a cycle
the two sides made together.
