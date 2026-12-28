# Seedborn (working title)

A mobile-first arcade evolution game: the player is a seed of life that lands on a
random planet, evolves, builds a civilization and spreads into a universe of rivals
that evolved by the same rules. The project is at the prototype stage. One developer
builds it, with agents through minion-army (issues → pull requests into `dev`).

## Stack

- Godot 4.7.2 with GDScript, pinned in `scripts/godot.sh`, which downloads it into
  `~/.cache/seedborn/godot/` on first use: the Linux build (x86_64 or arm64) or the
  macOS universal build. Never call a system `godot`. On macOS, the scripts need
  `brew install bash flock`.
- Mobile renderer, portrait. Gameplay is 2D. 3D only for showpieces, such as the
  planet globe.

## Commands

| Task | Command |
|---|---|
| Test (all) | `./scripts/test.sh` |
| Test while working: only the files or folders the change touches. Before every push, run the full suite locally (decided 14 Dec 2026) | `./scripts/test.sh tests/story tests/game/test_game_state.gd` |
| Lint (format, gdlint, determinism rule) | `./scripts/lint.sh`, or `./scripts/lint.sh --fix` to format first |
| Run Godot (editor, game, any flag) | `./scripts/godot.sh <args>` |
| Open the globe preview | `./scripts/godot.sh --path . res://src/render/globe_preview.tscn` |
| Browser tests of the web build (Playwright, emulated iPhone Safari and Android). CI runs them on every push to `dev`, and on a pull request only when it touches shaders, the export or the web tests (`.github/workflows/web-test.yml`) | `./scripts/web_test.sh`, or `--no-export` to test the build in `build/web/` |
| Build for phones | `./scripts/export.sh web` or `./scripts/export.sh android` (Android needs an SDK and the key from `scripts/make_signing_key.sh`) |
| Screenshot of a screen at 720×1280 (needs a display) | `./scripts/screenshot.sh build/shots/map.png map 42 turns=3 press=LegendButton`; screens: `debug`, `map`, `tree`, `book`, `creature`; options in `tools/screenshot.gd` |
| Attach screenshots to a pull request | `./scripts/pr_shots.sh <pr number> <png>...` pushes them to the branch `shots/pr-<n>` and prints Markdown image links for the PR body or a comment |

Every push to `dev` publishes the web build to https://colla69.github.io/seedborn/ and the APK to `/seedborn.apk` there (`.github/workflows/phone-builds.yml`). The web build uses the `gl_compatibility` renderer, so a scene must work with it.

A long check runs through the `marketplace-base:test-runner` agent, which runs it on
Haiku and reports only what failed.

## Map

| What | Where |
|---|---|
| Seeded randomness for all world generation | `src/core/seed_rng.gd` |
| Test runner (no framework: a test is a `test_*` method) | `tests/run_tests.gd`, base `tests/test_case.gd` |
| Pitch, pillars, chapters, world generation, risks, open questions | `research/concept.md` |
| Competitor and market research behind "What makes it different" | `research/market-research.md` |
| The writer: narrator voice, story threads, review of story changes | `.claude/agents/narrator.md` |

## Conventions

- `research/concept.md` is the single source of truth for the design. A decision made
  in conversation goes into it, in the section it belongs to, not into a new file.
- Dates in the documents are absolute, such as "28 Nov 2026".
- The design is arcade, not simulation: life forms are made up, not bound to real
  science. Do not propose realism for its own sake.
- Mobile first: weigh every design idea against a phone's screen, controls and memory.
- Generation code is plain GDScript with no nodes or scenes, so it runs and is tested
  headless. Scenes only draw what it produces.
- Load scripts with `preload("res://...")`, not `class_name`: the global class cache
  does not exist in a fresh worktree before an import.
- Every declaration has a static type, loop variables included (`for x: int in ...`).
  `project.godot` turns untyped, unused and shadowing warnings into errors.
- Tests live in `tests/`, mirroring `src/`, as `test_<name>.gd` extending
  `res://tests/test_case.gd`.
- A screen is a phone screen: 720 px wide, and it scrolls only up and down. There
  are two exceptions. A map that pans both ways, such as the world map: its ScrollContainer
  sets the meta `pans_both_ways` to true. A row of tiles that scrolls only sideways on a
  screen that does not scroll itself, such as the trait tiles of Evolve (decided
  28 Dec 2026): its ScrollContainer sets the meta `scrolls_sideways` to true. Every screen
  has a test in `tests/ui/test_phone_screens.gd`. Tests that look at layout open the
  screen with `tests/ui/phone.gd`, since the headless test window is 1280 px wide.
- Do work only for what changed (decided 22 Dec 2026, after the map and the tree were found
  redrawing everything): a refresh restyles or redraws only what is different, nothing
  redraws a whole screen on every frame, and nothing walks all regions inside a loop over
  other items. Look a value up once and keep it.
- A bug fix comes with a test that fails without it and checks the cause, so the same
  mistake cannot come back unnoticed.
- Pull requests need no screenshots (decided 11 Dec 2026). The phone-screen tests check
  the layout.
- A new mark on the map gets its row in the Map guide in the same change: add it to
  `MARKS` in `src/game/hex_board.gd`, and the Map guide builds the row from it.

## Boundaries

- `secrets/` holds the Android signing key. Git ignores it. Never commit, print or
  move anything from it.

- Every random draw in generation goes through `seed_rng.gd`, with a child seed from
  `derive(seed, "<generator>")`. Never `randi()`, `randf()` or a new
  `RandomNumberGenerator`: the same seed must give the same world on every device.
- Never change the pinned numbers in `test_output_is_pinned` to make a test pass. A
  change there breaks every shared seed, and only the user decides it.
- Do not design or build a copy of an existing game (Spore, Thrive or others). The
  research names them only to show what Seedborn does differently.
