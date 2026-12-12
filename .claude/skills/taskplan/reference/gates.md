# Gates: protected paths, sign-offs, fix rounds, skipping verify

## Protected paths

A project may protect paths, such as fixtures holding agreed expected values, and tag a task by
the paths it changed. `tp changes ID` shows what your branch changed and which rules each file
matches. If `tp done` refuses with `E_PROTECTED_PATH`, undo your change to those files; if the
change is genuinely needed, block the task and say why. Only a person at a terminal may allow a
path (`tp edit ID --allow-path`). A tag `tp done` adds (`implied_tags` in its output) may mean the
task now needs sign-offs or a checkpoint.

## Sign-offs

Some tags need sign-offs from named roles before `tp done` closes a task. A verifier runs
`tp attest ID --role ROLE --result pass|fail --note "why"` on a doing task; it must not be the
agent that started the task (`E_SIGNOFF_ACTOR`). Read the task with `tp show ID --blind`, so you
judge the work, not the builder's notes or another verifier's verdict. `E_SIGNOFF_MISSING` from
`tp done` lists each role as `missing`, `failed` or `stale`: a sign-off goes stale when the work
changes after it, so a fix needs a fresh review. `tp status` lists `awaiting_signoff`.

## Fix rounds

A project may set `max_rounds`: each `tp done` refused by a failing verify or a failed sign-off
counts a round, and the last one blocks the task (`details.blocked: true`). Iterate with
`tp verify`, which counts nothing, and run `tp done` when you expect it to pass.
`tp unblock --reset-rounds` is the owner's.

## Skipping verify

`tp done --skip-verify --reason "..."` exists, but only for a task whose verify genuinely cannot
run here; it tags the task `verify-skipped` for review. Some projects disable it.
