# Seedborn review rules

These rules add to the review skill. Read `CLAUDE.md` first: its Boundaries are findings
when broken.

## Always check

- **Determinism.** Every random draw in `src/` goes through `src/core/seed_rng.gd`, with a
  child seed from `derive(seed, "<generator>")`. Each generator must use its own label, so
  a new draw in one generator never shifts another. A shared label is a finding.
- **Pinned numbers.** If the diff changes an expected value in a test named
  `test_output_is_pinned` or in another pinned test, give `VERDICT: OWNER`: every shared
  seed would give a different world, and only the owner decides that.
- **Generation stays headless.** Code in `src/world/` and `src/evolution/` uses no nodes,
  scenes or engine singletons other than the ones `seed_rng.gd` wraps.
- **Tests that can fail.** A test for a generator checks real values or real properties
  over many seeds, not only that the code runs.
- **Mobile.** A scene change keeps a portrait layout and touch targets of at least 48 px.
  `tests/ui/test_phone_screens.gd` must pass, and a new screen must get a test there. A
  test that checks layout must open its screen with `tests/ui/phone.gd`: the headless test
  window is 1280 px wide, so a screen opened in it hides what would not fit on a phone. A
  test that expects content wider than the phone screen, or a sideways scroll, is a
  finding, except in a ScrollContainer marked with the meta `pans_both_ways` (the skill
  tree).
- **Screenshots.** A pull request that changes what a screen shows must have screenshots
  of the branch at 720×1280 in its description or a comment. A before shot on `dev` is
  needed only when the change moves or resizes something already on the screen;
  otherwise one line saying what `dev` shows is enough. A missing screenshot is a
  finding by that rule. Look at them: a cut-off, overlapping or see-through layout is a
  finding too.
- **A bug fix brings its test.** A pull request that fixes a bug must add a test that
  fails on `dev` without the fix. The test must check the cause, such as the screen size
  the bug needs, not only the case that was reported. A fix without that test is a
  finding.

## The story check

Run it when the diff touches `src/world/`, `src/evolution/` or `data/`, and when
`scripts/stories.sh` exists on `dev`. Without the script, skip it and say so in the review.

1. Run `./scripts/stories.sh` for the stories on `dev`, and `./scripts/stories.sh <commit>`
   for the stories of the pull request. Both print the same fixed seeds.
2. Read every story of the pull request as a player would, and compare it with the same seed
   on `dev`. Seedborn is arcade, not science: made-up life is fine, but each step must
   follow from the one before it.
3. Report these as findings, with the seed and the step:
   - A step that does not follow from the planet or from an earlier step, such as eyes on a
     planet with `light` 0.
   - A contradiction inside one story, such as a heavy, low body that also flies on a
     high-gravity planet.
   - Stories that became more alike: two seeds with different planets now tell almost the
     same story, or the pull request makes the stories less varied than on `dev`.
   - A story with nothing in it: a seed whose life gets no trait that its planet explains.
   - In the tree under `-- tree --`: a trait that does not grow out of its parent
     (`after`), such as a smell trait after an eye trait with nothing between; an
     exclusive pair (`closes`) where the two traits are not a real either-or for the
     body; a trait the planet's lines contradict, such as a floating body at gravity 4.
   - When the tree is not printed yet (the story printer is older on `dev`), read the
     changed traits in `data/traits.json` against their parents by hand.
4. Give `VERDICT: CHANGES` for a clear break of logic. Give `VERDICT: OWNER` when the
   question is taste or design, such as whether a sense or a body plan is plausible enough
   for the game. Name the seeds the owner should read.
5. In the review, quote two or three stories of the pull request in full, so the owner can
   judge them without running anything.

## The narration check

Run it when the diff touches the narrator's lines, story threads or the end-of-game book.

1. Read `.claude/agents/narrator.md`: its voice, flow and phone rules are the review rules
   here. When the Agent tool is available, start the `narrator` agent with "Review" and the
   pull request's branch instead, and use its report.
2. Read the turn stories of a few fixed seeds from start to end, on the pull request and on
   `dev`.
3. Give `VERDICT: CHANGES` for a break of those rules, such as a thread that never closes,
   a line in the second person, or a line that states something the game did not do. Give
   `VERDICT: OWNER` when the question is taste, such as whether the voice is right.
4. Quote two or three passages in full, so the owner can judge them without running
   anything.
