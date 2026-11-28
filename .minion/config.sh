# minion-army config for seedborn. Only the settings that differ from the defaults.
# The defaults are in project.example/config.sh of colla69/minion-army.

# Godot is pinned and downloaded by scripts/godot.sh into ~/.cache/seedborn/godot/.
# The loop's machine needs curl and python3 for that first download.
WORKER_TOOLS=('Bash(./scripts/test.sh)' 'Bash(./scripts/test.sh *)' 'Bash(./scripts/godot.sh *)')
REVIEWER_TOOLS=('Bash(./scripts/test.sh)')
