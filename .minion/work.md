# Seedborn rules for a worker

- Your run ends when you end your turn, and whatever is still running ends with it.
  You must start every agent, such as the `narrator`, and every long command in the
  foreground, and wait for its result in the same turn. You must never end a turn
  while something you started still runs. Why: on 12 Dec 2026 the worker on #338
  started the narrator in the background, ended its turn to wait, and lost the
  rewrite twice.

- Before you push, run the full suite `./scripts/test.sh` and `./scripts/lint.sh`
  locally, in the foreground, and push only when both pass. This replaces the skill's
  "only the tests that cover your change". Owner's decision, 14 Dec 2026.
- Commit all your changes at the end of the work, then push. Do not push after
  each step. Nothing may stay only on your machine when your run ends. Why: on
  14 Dec 2026 the fixer of PR 488 ended with its fix commit 00da3fe never pushed.
- Right before you push, run `git fetch origin dev`. If your branch has fallen
  behind `dev`, run `git merge origin/dev`, resolve any conflict, run the full suite
  again, and then push.
