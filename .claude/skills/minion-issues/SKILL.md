---
name: minion-issues
description: How to write issues for minion-army and work with the minions in seedborn, so a worker can finish without stopping to ask, and the owner is asked only what is theirs to decide. Use whenever writing, rewriting or releasing an issue, answering a `needs-input` issue or PR, passing on an automatic review's questions, or reporting on the minions' work.
---

# Writing issues and working with the minions

A worker reads only the issue, `CLAUDE.md` and the code. A worker that meets an open
choice stops with `needs-input`, and the question lands on the owner. So the issue must
settle every choice before a worker starts, and the owner must only see design questions
that nobody has answered yet.

## 1. Before writing an issue

1. Grep `research/concept.md` for the topic. If it already decides something, the issue
   follows it and quotes it with its date. You must not recommend going against it
   without first telling the owner that it reverses a decision of that date.
2. Search the earlier issues and PRs on the topic, including closed ones and their
   comments. An answer the owner gave there still holds. You must not ask it again.
3. Read the code the issue will touch. Name the files and functions, and check every
   fact you state, such as a current behavior or a cause, against the code or a run.
   If you cannot check something, write "not checked" next to it.
4. If the owner decided something in the conversation, write it into `concept.md` in the
   same turn, in the section it belongs to.

## 2. What the issue holds

Write it in the order below, in plain English that a worker cannot misread.

- **Blocked by #N**, when it depends on another issue. Set the real GitHub link too
  (step 3); the line in the body alone does nothing.
  Block an issue only on what it really needs: code, data or a rule that another issue
  builds and that this one uses. Sharing files, being next in a plan or merely touching
  the same screen is no reason; a merge conflict is cheaper than a worker waiting. Do not
  chain a plan in a line. Give each issue only its true blockers, so as many issues as
  possible run at once (owner, 11 Dec 2026).
- **What**: what the player sees today, what is wrong with it, and the cause with file
  and function. Quote the owner's decision and its date.
- **What to build**: numbered steps. Make every choice a worker could stop on. Typical
  ones:
  - which of two fixes, such as changing a test or changing the code;
  - how a test checks, such as at the moment a passage is told or at the end of a skip;
  - which existing rule stays, such as "Do not change `GameState.is_open`";
  - names of new constants, files and buttons.
- **Done when**: checks a worker can run.
  - A bug fix: a test on the cause that fails without the fix (`CLAUDE.md`).
  - A screen: it fits 720×1280 and scrolls only up and down (`CLAUDE.md` names the
    two exceptions), with a test in
    `tests/ui/test_phone_screens.gd`. No screenshots.
  - Story text: the narrator agent reviews it, and the PR quotes the seeds to read.
  - Played-game tests: if the change alters what happens in a game, such as the map,
    world generation, the clock, traits or the story, name the tests that play whole
    games and will move: `tests/story/`, `tests/game/test_game_state_choice.gd` and
    `tests/ui/test_phone_screens.gd`. Then tell the worker what to do when one fails:
    find the cause; if it is a bug, fix it with a test on the cause; if the test only
    assumed the old world, change its seeds or numbers and keep what it checks. The
    worker stops only for a pinned number. Both #363 and #368 stalled on 13 Dec 2026
    because their issues left this out.
  - Tests: the full suite stays at about 8 minutes at most on CI.
  - Pinned numbers: `test_output_is_pinned` stays unchanged. If a pinned number would
    change, the worker stops with `needs-input`; that is the owner's call.
  - Randomness: every draw goes through `seed_rng.gd` with its own `derive` label.

Keep an issue to one pull request. If it touches the clock, the map screen and the story
at once, split it into issues linked by blocked-by.

## 3. Releasing

1. Release only when the owner asks for it in words.
2. Set each blocked-by link:
   `gh api -X POST repos/colla69/seedborn/issues/<n>/dependencies/blocked_by -F issue_id=<id>`,
   where `<id>` comes from `gh api repos/colla69/seedborn/issues/<blocker> -q .id`.
3. Check each link:
   `gh api repos/colla69/seedborn/issues/<n>/dependencies/blocked_by -q '.[].number'`.
4. Add `agent-ready` to all issues of a plan at once. The workers take them in the order
   the links allow.

## 4. When a worker or a review asks

When an issue or PR gets `needs-input`, or an automatic review has points "for the
owner":

1. Read every comment on the issue and its PR, and the earlier PRs of the same
   `issue-<n>` branch.
2. Sort each question:
   - **Answered already** in `concept.md`, an earlier comment or the issue: answer it
     yourself and quote the source.
   - **Technical**, such as how a test checks, which of two code fixes, or a file layout:
     answer it yourself. Pick the option that keeps the game's rules and the story as
     they are.
   - **Design or taste** that changes what the player sees and that nothing decides yet:
     this goes to the owner.
3. If no question is left for the owner: post the answer on the issue or PR, remove
   `needs-input`, add `agent-ready` (or, on a PR, let the fixer continue), and tell the
   owner in one line what you answered.
4. If questions are left for the owner: ask them all in one message. Each one gets a
   short summary of what happened, the options and your recommendation, and you must
   have checked the recommendation against `concept.md` first.
5. When the owner answers: post the answer on the issue or PR in the same turn, and put
   design decisions into `concept.md`.

A worker that stops without a question and without a PR (as #210 did on 6 Dec 2026,
exactly one hour after it started) needs no answer. Tell the owner it stopped, then
release it again when the owner says so.

## 5. Hands off

- Merge a minion PR only when the owner says so in words. Merge your own PRs (concept,
  `CLAUDE.md`, `.minion/`, `.claude/`) into `dev` when CI passes.
- Do not watch the minions' PRs or report on every step. Report when the owner asks.
- An issue whose PR merged into `dev` is done, even if GitHub still shows it open.
- In a report, state only what a label, a comment or a run shows. If you have not
  checked something, say so.
