# minion-army config for seedborn. Only the settings that differ from the defaults.
# The defaults are in project.example/config.sh of colla69/minion-army.

# Godot and gdtoolkit are pinned and downloaded by scripts/godot.sh and scripts/lint.sh
# into ~/.cache/seedborn/. The loop's machine needs curl, python3 (with venv) and flock.
WORKER_TOOLS=(
  'Bash(./scripts/test.sh)' 'Bash(./scripts/test.sh *)'
  'Bash(./scripts/lint.sh)' 'Bash(./scripts/lint.sh --fix)'
  'Bash(./scripts/godot.sh *)'
  'Bash(./scripts/stories.sh)' 'Bash(./scripts/stories.sh *)'
)
REVIEWER_TOOLS=(
  'Bash(./scripts/test.sh)' 'Bash(./scripts/lint.sh)'
  'Bash(./scripts/stories.sh)' 'Bash(./scripts/stories.sh *)'
)
