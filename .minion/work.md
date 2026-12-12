# Seedborn rules for a worker

- Your run ends when you end your turn, and whatever is still running ends with it.
  You must start every agent, such as the `narrator`, and every long command in the
  foreground, and wait for its result in the same turn. You must never end a turn
  while something you started still runs. Why: on 12 Dec 2026 the worker on #338
  started the narrator in the background, ended its turn to wait, and lost the
  rewrite twice.
