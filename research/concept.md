# Seedborn (working title)

Draft from 28 Nov 2026. Idea stage, nothing built yet.

## The pitch

You are life itself. Life starts on a random planet, adapts, thrives and survives, then
spreads into a universe where other kinds of life have evolved on their own. The
endgame is to conquer that universe.

Tagline candidate: **"Evolution doesn't care."**

## Backstory

The Big Bang scattered the seeds of life across the universe. The player is one of
these seeds and starts their evolutionary adventure wherever it lands.

- **The random planet** is simply where the player's seed happened to land.
- **The rivals** are other seeds from the same Big Bang. They landed elsewhere and grew
  by the same rules.
- **The endgame:** all the seeds of the Big Bang finally meet.
- **The intro:** the Big Bang, seeds scatter across space, and the camera follows the
  player's seed down to its planet. This is also a first taste of the zoom from space
  to cell.

## The story

Decided on 29 Nov 2026. The game tells the story of the player's population as they
play, and at the end the player has a book of three chapters, one per chapter of the
game. A **narrator** tells it, as in a film or a documentary: a voice that watches the
species, not the seed speaking in the first person. At the end of each turn the narrator
tells what happened and why, and links it to the turns before, so the rounds read as one
story and not as a list. At some moments it stops and hands the player a choice. The
choices come only from moments the game already has, so each one changes the game as
well as the story:
- a planet event is announced: flee, or stay and harden;
- a mutation appears in one group: keep it, or let it go;
- the species meets a rival: fight, or move away.

The story should flow, not come in chunks. It flows through **story threads** that run
across turns: a thread opens (the ice is announced), builds (the species moves south),
peaks (the cold arrives) and closes (the survivors harden). Each turn's text picks up the
open threads ("Three turns after the ice…") instead of starting fresh, the narrator
foreshadows what the game already announces, and the text appears during the turn's
animation, not in a panel after it.

Decided on 1 Dec 2026: the story is **discursive**. Each stretch of time (see "Time
skips" in chapter 1) gets a passage of several sentences, not a line, and it carries
information: what the species lives on, what it lacks, who threatens it, and what the
years did to its numbers. More threads run at once and across more stretches. Why: the
owner played the first narrated build and found it far too thin. Filler such as "Seasons
passed, and little changed" means a thread is missing, not that the stretch was quiet.
The story also **gives the species a want**. A thread names what the species cannot
reach yet ("The vents to the east glowed warm, but none who went there came back") and
closes when a trait or a crossing gets it there. That is the player's reason to evolve.
The old limit of three sentences and about 240 characters per turn is dropped.

Decided on 6 Dec 2026, with the clock (see "Time runs on a clock" in chapter 1): the
story comes **when something happens**, not at the end of each turn. Where this clashes
with "at the end of each turn" and "each stretch of time" above, this wins.
- A passage comes after a moment: an event is announced, arrives or ends, the species
  reaches new land, a trait evolves, a rival appears, a fight ends, or a population dies
  out.
- When nothing has happened for a while, a quiet passage comes now and then. The gap is
  counted in game years, so it follows the clock's pace number and leaves time to read
  at 1×.
- Moments close together make one passage, not a stack.
- The book grows during play (what it tells: see 23 Dec 2026 below).
- At 5× and 10× the passages still show as text; only the voice is
  silent.

Decided on 11 Dec 2026: a passage is **one moment told as cause and effect**, like a
written book, not a stack of thread lines. Why: the owner read "From then on, their kind
was not bound to the Volcanic Vents. It was only where life had started. Yet more ground
came under their kind…" and called it puked language. The owner's example of what it
should read like: "As time passed, the younger generations grew a rust gut to digest
the food of the volcanic vents where they had started. The new energy let them spread
to new lands, but those lands were held by another species. Will they be friendly, or
will a battle for power ensue?"
- Each passage is built around one moment and says, in order: what changed (the trait
  or the event, by name), why it mattered (what it let the species do), and what it led
  to.
- The written text names the species, the trait, the land and the rival. The voice
  still names nothing (see "The voice").
- A passage may end on a question or a hook when a thread is left open, such as a rival
  at the border.
- Thread beats that happen in the same moment are joined into these sentences, not told
  one line per thread.
- The writer agent writes the lines and reviews the change.

Decided on 12 Dec 2026: passages are **short and fade away**. Why: the owner found the
text too long, too plain and taking too much of the phone screen. Where this clashes with
"several sentences" (1 Dec 2026) above, this wins.
- A passage is one or two vivid sentences, about 25 words at most. It still tells one
  moment as cause and effect, but it shows what happened instead of explaining the rules:
  "The volcano woke. Half the Plains went quiet."
- A third sentence is allowed only when a new thread opens in that passage (decided 13
  Dec 2026). Why: with two sentences, the threads already running filled both, and new
  moments such as a lost fight, a flight into a new land or thin ground were never told.
  The new thread takes the third sentence, so it is always told. Such a passage may run
  to about 35 words.
- The story strip fades out after about 6 seconds, or when the voice has finished,
  whichever is later. The history and the book tell what happened, not every passage
  (see "the book tells each thing once" below, 23 Dec 2026).
- No empty lines: a sentence that tells the player nothing new is cut.
- Trait descriptions are rewritten the same way: shorter and more vivid. The writer
  agent writes them.

Decided on 12 Dec 2026: the **species sheet tells who the species is**.
- It opens with the lifespan: "The <Name> live about N years."
- Then a short description built from the seed, so it exists before any trait: where the
  speck landed (the biome) and what kind of world it is (sky, gravity, climate). The
  owner's example of the tone: "They began as a speck that fell into the Plains of a
  heavy, dim world. Soft, slow and blind. Nothing hunts them yet, because nothing knows
  they are there."
- Each trait kind (body, sense, metabolism, origin) owns one sentence. A new trait
  rewrites its kind's sentence, so the description stays about 4 to 5 sentences and
  always describes the species as it is now.
- The writer agent writes the sentence pieces into a data file while the game is built.
  The game picks them with the seed, so the same seed gives the same page and nothing is
  written live.

Decided on 30 Nov 2026: when the species spreads or moves back into a land the story
told them gone from, by a flight or an event that found the land empty, the book and the
turn text say they went back ("Some of them went back into the Plains."). The line for
a new land reads as going on, so it would turn a return into more flight.

The narrator does not write live in the game: it would break the same-seed rule, cost
something every turn and need a network. The lines are written while the game is built,
by a writer agent on the development side that knows the narrator's voice and how a story
is built, and that reviews every change to the story for flow. The lines are written by hand and
filled in by the seed and the player's choices, so the same seed and the same choices
give the same book. Why: the game felt like a set of dials, and a story gives each
choice a reason and an outcome (see section 4 of
[market-research.md](market-research.md)).

Decided on 30 Nov 2026. The History panel on the map screen shows the story so far, like
the book while the game is still running. It holds every turn's story text, oldest first,
with no turn headings, and starts a new paragraph where a new thread opens. It opens
scrolled to the newest text. A tap on a sentence about a region shows that region on the
map. Why: History and the story come from the same facts, and a list of facts beside the
story told the same turns twice.

Decided on 23 Dec 2026: **the book tells each thing once, and History shows the book so
far**. Why: the owner found that the book "seems to keep repeating itself" and is "not
nice to read". Where this clashes with "every turn's story text" (30 Nov 2026) or "each
passage goes into the book" (6 Dec 2026) above, this wins.
- History shows the same text as the end book, written up to now. It keeps the tappable
  land names and opens at the newest text. An older sentence may read a little
  differently the next time it opens, because the book is written anew each time.
- A trait is told once, when the species first gains it. Its loss is told once, and only
  if the species does not have it now. A trait that fades and returns is not news.
- A list of traits names at most three, and a paragraph has at most one such list.
- A kind of hunter is introduced once, not again in each land it lives in.
- An event the species sits out is told in full the first time. The next one of the same
  kind gets one sentence, and none if it ended the same way as the last one told. An
  event the species fled from or died of is always told in full.
- The passages on the map and the voice stay as they are.

Decided on 23 Dec 2026: when the species dies out, **the map stays** and a panel on it
says so. The book opens only when the player taps the panel's button. New game stands at
the end of the book's pages, not at the bottom of the screen. Why: the book took the
map's place in the middle of play, with New game exactly where Evolve and the speed
buttons had been, so a tap meant for the map could start the planet again.

Decided on 23 Dec 2026: the panel **explains how it happened**: how far they fell and how
fast, the biggest causes with their share, and what could have helped. An event that cuts
births counts as the cause, not old age. Why: the owner wants the player, and himself, to
understand what is happening. It also names up to two traits the species could have
bought in its fall, and a tap opens the tree on them, for reading only (decided 23 Dec
2026).

### The voice

Decided on 29 Nov 2026. A warm voice reads the story aloud all the time, so playing
feels like being read a book. Why: the owner tried the first story strip and found one
line of text under the map far too little.

- **Every turn speaks.** There are no filler lines (changed on 2 Dec 2026, issue #138).
  A stretch with nothing new goes on with an open thread: life confined to the land
  where it began, a land it wants and cannot reach, its numbers rising and falling, and
  generations passing.
- **Generated once, at build time.** Each handwritten line is turned into an audio file
  with a text-to-speech service and a warm voice, and the files ship with the game. No
  voice is made during play: it would need a network, cost money per line, and need a
  server to hide the service's key. A voice actor can replace the files later.
- **Spoken lines name nothing.** A recording cannot fill in a region or a trait, so the
  voice says "They crossed into new ground" and the map lights the region. The written
  text may keep the names.
- **The voice is never cut.** When the player ends the turn while the voice speaks, the
  line finishes during the next turn and the next line waits for it. If this feels slow,
  the fallback is to fade the voice out and start the new line.
- **The game waits for the voice** (decided 1 Dec 2026). The passages are long now, so
  the next time skip plays its years only once the voice has finished, or the player
  taps to skip the rest of the passage. Replaced on 6 Dec 2026 by the clock (see "Time
  runs on a clock" in chapter 1): the clock does not wait for the voice.
- **The voice speaks only at 1×** (decided 6 Dec 2026). At a faster speed it stays
  silent, and the story text still shows.
- **Made with Kokoro, locally and for free** (decided 1 Dec 2026). The voice tool
  `tools/voice/make_voice.gd` makes the files with Kokoro, a free text-to-speech model
  (Apache 2.0) that runs on the owner's machine with no key. Its `--preview` speaks a few
  lines in several voices, so the owner can pick one by ear. ElevenLabs, which costs
  money, stays as an option (`--engine=elevenlabs`).
- **The owner must make the audio.** Until the owner runs the voice tool, the game has no
  voice to play (checked on 1 Dec 2026: `assets/voice/` does not exist).
- **A speed setting**, about 1× to 1.5×, at a natural pitch.
- **The player picks the device's text-to-speech voice** in the Voice panel (decided
  6 Dec 2026). Default keeps the automatic pick.
- **Ambience** plays under the voice: soft music and sound.

Size: a few hundred lines of about 6 seconds, compressed, is roughly 10–20 MB. Longer
passages and more threads will raise this; measure it once the new lines exist.

## Pillars

- **Arcade, not simulation.** The life forms are unknown and made up, not bound to real
  science. Thrive already covers the scientific approach.
- **Mobile first.**
- **One big system.** Every layer reads and changes the same world. It should feel like
  one universe, not three mini-games.
- **Fully random start.** The player doesn't choose the planet.

## The chain

Planet → chemistry → traits and senses → civilization and tech → space

Each link shapes the next one. Effects also flow back up: a new biome in chapter 3 can
send the player back to chapter 1 to adapt.

## Starting planet

- The game generates the planet at random. The player gets what they're given.
- A few visible dials define it: temperature, light, gravity, radiation, atmosphere
  (levels 0–4), the liquid (water, ammonia, methane, molten rock, none) and the
  geology (the 2–3 materials the planet is rich in: carbon, iron, copper, crystal,
  silicon, sulfur).
- Numbers give small differences, categories give big ones. Variety comes mainly from
  the categories (liquid, geology, life chemistry), not from more numeric dials.
- Each dial has a visible effect, so the player understands why their life turned out
  the way it did. Example: a dark planet means no eyes, high gravity means low, heavy
  bodies.
- Safety rules against early frustration:
  - Life is always possible. Every planet is survivable, just in different ways.
  - The first game softens the planet while the player learns: it is the same planet
    as the seed's wild one, with every level held to 1–3 and a mild liquid (decided
    28 Nov 2026).
- Idea: players could share planet seeds, like Minecraft worlds.

## Life chemistry

What life is built from and lives on. The planet decides which chemistries are
possible: its geology, temperature and liquid. Decided on 28 Nov 2026.

| Chemistry | Character | Leads to in later chapters |
|---|---|---|
| Carbon | fast, soft, adaptable | biology-based tech |
| Iron | heavy, armored, senses magnetism | magnetic navigation, metal tools from the body |
| Copper | conducts, signals by electricity | electric communication, early "radio" |
| Crystal | slow, nearly immortal, bends light | optics, light-based tech |
| Silicon | rock-like, lives in lava seas or frozen methane seas, never in water | thrives on extreme planets, hot or frozen |
| Sulfur | toxic, lives at volcanic vents and in the dark | acids, chemical weapons |

Traits can require a chemistry, like the planet dials. Example: Magnet Sense needs iron.
Every chemistry trait also needs a planet dial or a liquid, so chemistry and planet
together decide the traits.

Arcade, but not against plain science where it is cheap to be right: water breaks
silicon compounds down, so silicon life lives only in molten rock, liquid methane or on
dry worlds. Decided on 28 Nov 2026.
The chemistry flows into the tech tree: iron life never has to discover metal.

**The player chooses the chemistry** (decided 12 Dec 2026). After the planet is
revealed, the player picks among the 2–3 chemistries it allows. Each shows a card with
its name, a one-line description and what it leads to later ("Iron: never has to
discover metal"). The seed still decides the planet, so the start stays random, and
the chemistry becomes the player's first real decision.

## World generation

The full game is too big to generate up front, and content made up on the fly tends to
be bad. Seedborn solves both with seeds.

- **One seed per game.** The seed decides everything: the planet, the evolution tree,
  the tech tree and the rivals. The same seed always gives the same game, so a shared
  planet seed shares the whole run.
- **Handmade parts, seeded routes.** The team designs the building blocks by hand:
  traits, body parts, biomes, techs and the tags that link them. The seed only picks
  and combines them. Every branch can still be tested and balanced by hand. Traits are
  handmade too since 23 Dec 2026 (see "Evolution: three trees"); from 6 Dec 2026 until then
  the seed built most of them from parts.
- **A chain of generators.** Each layer is generated from the seed plus the layer
  before it, the same way the chain works in play:
  1. Seed → planet and biomes (the easier part).
  2. Seed + planet → evolution: the seed picks the starting drop, and the planet decides
     which traits can grow.
  3. Seed + traits → tech tree, using the tags from "Tech from biology".
  4. Seed → rival seeds, each running the same chain.
- **Generate only what the player sees.** The game builds a layer in full detail only
  when the player reaches it. Rivals run as a few numbers (chapter, main sense,
  temperament) until the player meets them.
- **Save the seed, not the world.** A save file holds the seed plus what the player
  changed.

The main risk: if the parts combine too predictably, every run looks like "the same
blob in a different color". An early prototype of step 2 should test this.

**A huge map with biomes placed by logic** (decided 12 Dec 2026, before chapter 2). Why:
the owner wants the planet to feel huge, and found the maps so far random: 30 hexes, with
4 to 6 biome areas dropped on random hexes and grown at random. The globe did not use the
map at all.
- The map is the globe unrolled: about 64 by 40 hexes (2,560). The owner found a few
  hundred too small. East to west it wraps. Over a pole it goes on as on a real globe:
  scrolling north past the pole brings the player down the far side of the planet
  (half the map's width away), seen upside down. The find button turns north back up. The
  compass that did so before is gone (decided 22 Dec 2026).
- The seed makes three layers over it: height, wetness and warmth. Warmth comes from
  latitude (cold poles, warm equator), shifted by the planet's dials. Each hex's biome
  follows from them: sea in the low places, highlands on high ground, ice at the poles,
  vents along ridges and the sea floor, dust desert far from water. A hot planet has no
  ice; a frozen one has ice down to the equator. The player can read it and plan
  ("toward the equator for warmth"). Logic for the player, not realism for its own sake.
- The globe draws the same layers, so the globe page shows the world the player plays on.
- **Where life starts** (decided 13 Dec 2026, on PR #434): among the biomes with
  at least one inner hex, the seed picks one, each with the same chance (changed on 23 Dec
  2026; before, only the biomes whose tier 1 traits fit best). Then it picks a
  hex inside that biome, whose neighbours all share it, or any hex of it if none is
  inside. So starts vary across biomes, and the species never starts squeezed against a
  pole. Picking among inner hexes of all tied biomes at once made nearly every start
  the Plains, the largest land biome.
- The map zooms with a pinch. Far out it shows only biome colours and where the species
  lives; closer in, textures, numbers and marks as before; closest, later, chapter 2's
  towns. The map shows no predators, neither badge nor number: a tapped hex tells about
  them in its info (decided 23 Dec 2026, replaces the badges). Close in, hexes are bigger
  than they were on the 30-hex map. Only the hexes on screen are drawn. Zoomed out all the way, the map is a ball, the planet, which the
  player can turn and on which hexes can still be tapped.
- **Zooming is continuous** (decided 13 Dec 2026, after the owner found it chunky). The
  map follows the fingers with no steps and no standstill, and the detail level fades in.
- **The zoom ends at the ball** (decided 23 Dec 2026, after the owner played it). The map
  no longer turns into a separate 3D globe past its farthest zoom: the rolled-up map is
  the planet, and the player can still tap its hexes. This replaces the globe that grew out
  of the map (13 Dec 2026). The globe page behind the globe button stays.
- **The map answers the hand at once** (decided 23 Dec 2026, after the owner found the
  zoom smooth but its felt response late, and the mouse scroll too sensitive). The wheel
  zooms by how far the player scrolled, so a small nudge on a trackpad zooms a little, and
  most of the zoom happens right after the scroll. A drag moves the map from the first
  pixel; a finger that stays close to where it went down still taps.
- **The map rolls on after a drag** (decided 23 Dec 2026, after the owner found
  that it stops too abruptly). Let go while moving, the map keeps the hand's speed and slows
  softly to a stop. It rolls about as far as a list on a phone does, since the first, shorter
  roll still felt glued. A finger that rests before it lifts leaves the map where it is, and a
  touch stops a rolling map at once.
- **The flat map rolls up into the planet** (decided 22 Dec 2026, from pictures of a
  prototype in the game). As the player pinches out, the map curves more and more until it
  is a ball; pinching in unrolls it. It is an effect of the drawing only: the hexes and the
  seeds stay as they are. The planet never shows more than once: the farthest zoom fits one
  planet in height.
- **A button finds the species** (decided 13 Dec 2026). Like a "my location" button, it
  brings the map, from anywhere, back to the region where most of the player's species
  lives, close enough to read the numbers.
  It sits in the lower right corner, above the speeds, a little smaller than before (decided
  22 Dec 2026).
- **The globe is sharp** (decided 22 Dec 2026, after the owner found it far too blurry).
  It shows the map's flat biome colours with crisp, rounded, wobbly borders and a foam
  line along the coast, as the map's target picture does. No soft smear between colours,
  no glaring white spot on the sea and no spike at the poles.
- Every seed gets a new map. The planet's dials stay the same (`test_output_is_pinned`
  pins the planet, not the map).
- Spreading, events, rivals and EP are tuned again on the new map, measured over many
  seeds.
- Later, maybe: the species knows only the land around it, and the rest is unexplored.
- Planet events can change the map for good (decided 12 Dec 2026): a lava flow turns
  plains into a lava field, an ice age spreads the ice, a flood turns lowland into
  shallows. The map stays alive; which events do it and how often is tuned later.

## Three chapters

1. **Micro organisms to walking life** (chemistry level)
2. **Civilization** (intelligence and organization)
3. **Interplanetary discovery** (war, and adapting to new biomes)

- Each chapter has its own GUI and controls.
- Earlier chapters stay playable and keep changing the later ones. This is the main
  difference from Spore, where each stage disappears once you move on. Every chapter
  keeps running on its own in the background, whether or not the player looks at it
  (decided 12 Dec 2026).
- Navigation: tabs for now. A continuous zoom (pinch from cells out to space) may come
  later as the transition between them.

## Chapter 1: the loop

Decided on 28 Nov 2026 (the turns became a clock on 6 Dec 2026, see "Time runs on a
clock" below). Seedborn is a **strategy game**, and it is **turn-based**: short
turns fit a phone, the same seed and the same choices always give the same game, and
earlier chapters can keep running in the background (one turn in chapter 2 moves
chapter 1 a few turns on). When a turn resolves, the player watches it as an animation,
so the game does not feel static.

The player guides a population, not a single creature.

Decided on 1 Dec 2026, after the owner played the first build: nothing gave a reason to
evolve, the first turns were skipped only to collect points, and the numbers changed in
straight lines. The six points below answer that. Where they clash with an older point
of this section, they win.

- **Time skips, not turns.** The player never sees the word "turn". The button skips a
  stretch of time, and during it the population breeds, dies, fights and changes on its
  own, while the map plays it out. The stretch grows with the game: early life might skip
  1,000 years, a civilization 10. The exact lengths are an open question for
  playtesting, so each chapter keeps its length as one number that is easy to change.
  Inside the code a skip may still be a turn.
- **Time runs on a clock** (decided 6 Dec 2026; replaces the skip button). Time passes on
  its own, and the player sees it happen: populations rise and fall smoothly instead of
  jumping once per skip. Why: the owner wants to watch life grow, not see it in bursts.
  - The player can pause, and run time faster at 5× and 10× (11 Dec 2026; was 2× and
    4×, which the owner found too slow when testing). The clock pauses itself only while
    a choice waits (an event, a rival meeting, a fight) and while the first-time intro is
    open. Changed on 12 Dec 2026: no other panel or page pauses time, such as the stats,
    the globe, the history, the voice, the Map guide, the hints, the menu, the trees
    and a trait's details. Life goes on while the player reads, and a choice that opens
    meanwhile shows over them. (11 Dec 2026 already took the skill tree off the list.)
  - Every rate that moves with time follows one number, years per second at 1×, so the
    pace can be tuned after testing. It starts at 1,000 years in 5 minutes. Debug can
    change it on the phone.
  - Inside the code the rules still run in skips and inner steps, so the same seed and
    the same choices give the same game. The clock only decides when the next step runs,
    and the map shows the numbers moving between steps.
- **The seed of life.** The species starts with one trait, the seed of life, and lives in
  a single region. It is the ground all three trees grow from. The seed no longer hands out three
  starting traits. The game also starts with enough evolution points for the first trait,
  so the first act is a choice and not a skip.
- **Traits open the map.** Each kind of region is closed until the species can get there:
  fins for the seas, legs or wings for land. Whether it can live there is a second question
  (decided 23 Dec 2026, see "Getting there and living there"; before, one trait answered
  both). The whole home biome is open from the start: the species can spread and osmose
  through every region of the biome where life began (made clear on 13 Dec 2026). Rivals get
  the same: their home biome is open to them. The map shows each closed region with the
  traits that open it, and each trait card says which lands it opens, so the trees have
  a visible goal. Expanding is hard on purpose.
- **The map screen's look** (decided 11 Dec 2026, after the owner played it on a
  computer).
  - Decided on 23 Dec 2026: the bar fills the top of the screen up to the rail. The menu
    button stands at the top of the rail, and the book is the first entry of the menu.
  - Notifications float on the map, under the values at the top left (changed on 22 Dec
    2026, when the map took the whole screen): the event banners and the lines about
    events and fights. Each banner is only as tall as its text.
  - No turn hint line above the map (decided 12 Dec 2026): it took room on the phone.
    The hints stay, behind a lightbulb button on the rail at the right edge: a dot on it
    while hints wait, and a tap lists them all, most urgent first. When the species can evolve, a
    badge on the Evolve button says so. The way-out hint on a tapped home hex stays.
  - **The hints become "What's happening?"** (decided 12 Dec 2026, from sketches the
    owner liked): the place to go for answers about what is going on. Time keeps running
    while it is open.
    - Decided on 25 Dec 2026: the page shows one card per land, not four questions. Why:
      the four questions listed single hexes and did not know the groups and their
      dangers. The page has these parts, in order:
      - **Right now**: one card, the first that applies: a danger that a trait answers,
        an event waiting for a choice, a trait that is fading, the Spark of Mind ready to
        evolve, a step to evolve, or "Nothing needs doing now."
      - **Your lands**: one card per land the species holds, shrinking lands first, then
        lands with a danger and no answer. The card names the land, its life and whether
        it grows or shrinks, says why while it shrinks, and lists each danger with its
        answer or "No answer yet". One help line names the trait or move that helps most:
        a tap opens the tree on that land's group with the trait. A trait the species
        cannot take yet shows the shortest way to it (27 Dec 2026). A tap on the card opens its
        answer.
      - **What's coming?**: events on their way, without the one already in Right now.
      - **The way to the Spark of Mind**: what the Spark still needs, until it is held. A
        tap opens the Spark tab.
    - Tapping a line opens its answer: what causes it, with the game's real numbers,
      what would help (a trait or a move, and what it would change), and buttons to
      show it on the map or open the tree.
    - At the bottom, "How it works": short answers to the rules (EP, fit, dangers and
      answers, why regions shrink, rivals, events, the way off the planet), filled with the game's own
      numbers. The question about map marks opens the Map guide.
    - Decided on 23 Dec 2026: when the species is about to lose a fifth of its life or
      more, the first hint **names the trait that keeps the most alive**, with the
      numbers, and a tap opens the tree on it. The same link stands on the region's info
      and its answer page. Why: the owner died in an event without seeing what could have
      helped.
  - A choice (an event, a rival meeting, a fight) docks as a card just above the bottom
    bar, not as a popup over the screen (decided 12 Dec 2026). Time stays stopped until
    the player answers, but the map, the hex info, Evolve and the tree all still work, so
    the player can check first: evolve a trait that saves the population, or see there are
    not enough EP and move away instead.
    The card holds only the choice (decided 12 Dec 2026): a title that names what it is
    about, one short line, and two buttons that name the action and its target, such as
    "A few young were born with Frost Tail" / "Thick fur on a long tail. It may not
    last." / [Keep Frost Tail] [Let Frost Tail go], or "Volcano in the Plains" / [Flee to
    the Shallows] [Hold the ground]. The story passage goes to the story strip, never
    into the card.
    Panels (stats, history, map guide, voice, intro) are very dark glass:
    almost opaque, with the screen beneath only just showing through.
  - A fight leaves a mark on its hex until the next stretch of time starts, so the
    player sees where it happened.
  - **The Map guide explains only the marks** (decided 13 Dec 2026): the marks on the
    map and the rivals. Its biome rows go: a flat swatch in one fixed colour never
    looked like the textured tiles, and each planet now colours its biomes its own way.
    A tapped hex explains its own biome instead: the hex info names it and adds its one
    line, such as "Shallow water along the coast".
  - On a computer, every icon names what it means when the mouse rests on it.
  - The species sheet shows each stat's value first, then its name and line. Cards
    were rejected: they work badly on a phone.
  - The selected hex pops out (decided 12 Dec 2026): it lifts off the map, growing about
    20% (bolder after a phone test, 12 Dec 2026) and floating over its neighbours on a soft drop shadow, in a short springy
    animation. Its texture, circle and marks lift with it. There is no selection outline:
    a white line was hard to see on light biomes such as ice, and looked bad.
    Every hex can be selected and pops out when tapped, not only the hexes where the
    species lives (decided 22 Dec 2026).
  - A shrinking hex says why (decided 12 Dec 2026, after the owner moved into a region
    and watched it die with no reason given). When the species dies faster than it is
    born in a region during the current stretch of time, a small red down-arrow marks
    the hex at its bottom left. A tap shows how much it lost, then each cause biggest
    first (hunger, predators, events, rival fights, losses on the way) with what helps.
    Age is left out: every region has it, and nothing helps against it.
- **The planet tints the app** (decided 12 Dec 2026). Each game takes its colours from
  its own globe (`globe_params.gd`): backgrounds and the dark glass of panels take a very
  dark shade of the sea colour, buttons the same glass (changed on 22 Dec 2026; before, the
  darkened land low colour),
  and the accent (selection, the points gem, highlights) the land high or aurora colour.
  A water world plays in deep blue glass, a lava world in dark ember. Text and the
  colours that carry a meaning stay the same on every planet: warnings, fights, rivals
  and the red of too few points. Every tinted colour is darkened or lightened until text
  on it reads well.
  Every screen, the trees included, sits on the same tinted background, with no box
  of its own colour around its content (decided 13 Dec 2026).
- **One look for the whole game: Tide glass** (decided 22 Dec 2026, picked from three looks
  drawn on the target picture: https://claude.ai/artifact/B7vH1ZHECt7TA1ycWkA7AX). Every
  screen, panel and button follows it, on top of the planet's tint above:
  - Panels and buttons are dark, almost solid glass in the colour of the planet's deep
    sea, edged with two foam lines like the coast on the map: a clear inner line and a
    fainter one just outside it. Corners are fully round on buttons and wide on panels.
  - One warm accent fills the main action of a screen, such as Evolve or Keep it. No other
    button has it. The chosen option in a row, such as 1×, fills with the foam
    colour, and its text turns dark.
  - The map fills the whole screen, on a phone and on a desktop, and the panels and buttons
    float on it. No text lies on the map without glass under it, the story and the values
    at the top left included. The map's buttons stand in a rail down the right edge.
  - On a phone the game is upright only (decided 23 Dec 2026). A browser cannot lock the
    orientation, so while the phone is sideways the game keeps its upright size, a page
    asks to turn the phone back, and time stands still. Desktops and tablets are not
    affected.
  - The main action is the same gold on every planet.
  - The trait cards keep their approved parts. The layout of the trees is in "Evolution:
    three trees".
  - The numbers on the map are white with a dark outline, so they read on every ground,
    ice included, and on every rival's colour (decided 23 Dec 2026).
  - One typeface everywhere: Outfit, light for the book, medium for buttons and numbers.
  - An X at the top right closes everything that opens over the map: the trees, the
    globe page, the trait card and every panel (decided 22 Dec 2026). It replaces the
    words Back and Close. A "‹" stays only where it goes one step back inside a panel.
  - The mockup shows the direction, not exact sizes.
- **Report** (decided 23 Dec 2026): the Debug screen has a Report button, so a player can
  send what the game is doing straight from the phone. It opens a filled-in GitHub issue
  in the public repository, and nothing is sent until the player submits it there. A
  report holds only data about the game and the device, no personal data.
- **Hexes look like land** (decided 12 Dec 2026). Each biome is drawn with a texture
  from a shader (grass speckle, slow waves, ice cracks, glowing lava flow …), laid out by
  position on the map, so neighbouring hexes of one biome run into each other with no
  seam. Lines are drawn only between different biomes; how those borders look comes
  later. The seed shifts each texture, so two planets never look stamped from one tile.
- **The map's look: painted land with real borders** (decided 13 Dec 2026, after the owner
  found the hexes plain and saw their texture slide while zooming). Inspired by the calm,
  painted look of tile games such as Dorfromantik, in principle only: no copied art,
  shapes or palettes.
  - The texture sits on the land: it grows and moves with the hexes when the player
    zooms or pans, and never slides across them.
  - Each biome has a small hand-picked palette of 3 to 5 tones in place of a noise
    speckle. Palettes are checked in grey first: the biomes must tell apart by lightness,
    and hue only adds mood.
  - **Each planet colours its own land and sea** (decided 13 Dec 2026, after the owner
    found every sea blue whatever the planet). The planet shifts the biome palettes, so
    a sea still reads as a sea, but in that world's liquid:
    - the sea by its liquid: water blue, ammonia a pale milky teal, methane a dark
      amber-brown, molten rock a glowing orange-red under dark crust;
    - the land by the planet's geology: iron rusty reds, sulfur yellows, copper
      green-blue, crystal pale violet, carbon sooty greys, silicon pale sandy greys;
    - a dim star darkens and cools every colour, and a thick atmosphere adds a haze.
    The shift keeps each palette's order from dark to light, so the grey check still
    holds.
  - **Each planet grows its own props** (decided 13 Dec 2026). The biome decides where
    props stand and what role they play; the planet decides what they are and their
    colours, from its palettes:
    - growth on plains and dust desert comes from the planet's geology, mixed from its
      2–3 materials: carbon soft trees and ferns, crystal shards and spires, iron rusty
      spikes, copper blue-green branching growths, sulfur yellow chimneys and crusts,
      silicon glassy bubbles and domes;
    - the sea's props come from its liquid: low rocks with foam at their base, and foam, on
      water (rocks in place of kelp, decided 13 Dec 2026), floating pale
      bubbles on ammonia, oily slicks on methane, drifting crust plates on molten rock;
    - rocks, stalagmites, ice shards, crystal prisms, vent chimneys and cooled lava
      keep their shapes on every planet and take its colours.
  - One light comes from the top left. It lights the high side of a cliff, shades the low
    side and gives every prop a lit and a shaded face. Hexes of one biome stay seamless:
    the light does not draw tile edges.
  - Props are big, solid shapes, not thin pins: 0.32–0.5 of a hex radius, each at least
    half as wide as tall, and one hex's props stand together as a group (decided 13 Dec
    2026, after the first props looked like specks; #453).
  - Zoomed in, a few props stand on the land, placed by the seed: trees,
    rocks, ice shards, crystals. Zoomed out, the land shows only flat palette colours.
  - Borders replace the straight edge lines. Each biome has a height (water, low or high)
    and an edge material (sand, snow, ash, crystal grit, dust …). The border between two
    biomes is the first rule that fits:
    - water meets land: a coastline, a sand or shallow strip with a foam line;
    - water meets water: a soft fade, no line;
    - lava field or volcanic vents meet anything: a dark cooled-rock rim with a faint glow;
    - different heights: a cliff, lit on the high side, a shadow on the low side;
    - same height: a ragged blend, where the two fringes interlock with no line.
  - A border never follows the straight hex side: it wobbles, from the seed, so the land
    looks drawn, not tiled. It is worked out from the neighbours, so when an event changes
    a hex (lava turning sea into land) the coast redraws itself. A new biome needs only a
    height and a material, not a border for every pair.
  - **The target picture** (approved 13 Dec 2026, after the first round of look issues
    missed): `research/map-look-target.jpg`, one phone screen zoomed in. Every map-look
    issue aims at it. What it shows: no hex grid inside the land, the grid only on the
    tapped hex; smooth coasts with a sand strip and soft foam lines; a sea that fades
    from shallow to deep with no seams; forests made of trees, not a fill; highland
    cliffs lit from the top left with a soft shadow at the foot; props on every biome;
    soft light and no dark outlines. Drawn outside the game; its colours are one water
    and carbon planet.
    Where it differs from the lines above, the picture wins: growth on the plains stands
    in dense stands spanning several hexes, like the forests in the picture, not only a
    few props per hex; lines between biomes are smooth curves with no sharp corners; and
    nothing draws a dark line, not even at the map's rim.
- **The globe page tells about the planet** (decided 12 Dec 2026). Under the turning
  globe, which is smaller to make room, the page scrolls down through:
  - the planet's five conditions (temperature, light, gravity, radiation, air), each as
    its icon and a word such as "heavy" or "dim";
  - the ambient: two or three vivid sentences built from the seed, such as "A heavy, dim
    world under a thin, cold sky. Storms crawl across the ice, and the seas never
    freeze.";
  - the biomes on this planet, one row each: colour, name, share of the land, and one
    vivid line ("Grass to the horizon, and nowhere to hide").
  The writer agent writes the sentences into a data file and the seed picks them, so the
  same planet always reads the same.
- **The planet hangs among the stars** (decided 13 Dec 2026). The globe page shows the
  planet in front of a field of stars with depth: near stars move more than far ones
  when the globe turns or the page scrolls. The seed lays out the stars. This view may
  later grow into chapter 3's universe; that is not decided yet.
- **A living population.** Numbers do not change in straight lines. Births grow with
  the population and with how well the region fits, so a small group grows slowly, then
  fast, then levels off near what the region can feed. Deaths have causes: age, hunger
  when the group outgrows its food, planet events, predators and rivals. A boom can end
  in a crash. A seeded swing makes good and bad seasons, so the same seed still gives
  the same numbers. Arcade, not simulation: the rules stay few and readable.
- **Thousands per region, and a lifespan** (decided 11 Dec 2026, after the owner felt
  that events never kill and a species cannot die out; a measurement of 50 seeds over
  40,000 years of scripted play found none that died out). Why: the owner wants to watch
  life grow, and wants death to be real.
  - A region holds thousands of individuals, not tens: every number of individuals is
    100 times today's. The map shows them short, such as "8.2k"; the sheets show them
    in full.
  - Every species, rivals included, has a **lifespan** in years, from its stats:
    Toughness and Hardiness lengthen it, Fertility shortens it. Most life lives tens or
    hundreds of years. Life that lives thousands of years is the edge case.
  - Old age takes every individual within its lifespan, and births replace them. So a
    short-lived species turns over many generations in a stretch of time: it booms fast
    and crashes fast. A long-lived one barely changes: it holds through bad times and
    grows slowly. Each generation grows with the fit of the land and the season, and
    shrinks in land it barely fits.
  - Planet events cut births, besides killing. Under an event a short-lived species can
    fall within seconds, and a species can die out.
  - Played at 10×, the numbers jump every few seconds. The owner wants that.
- **Two kinds of enemy.** **Rivals** are native species grown from the same seed. They
  hold regions at the start, spread like the player's species, and fight for land; their
  traits against the species' traits decide who wins. **Predators** live in regions and
  eat part of the population there, even where the species holds the land. Predators
  and prey rise and fall in cycles: when the prey thrives, the predators multiply, the
  prey crashes, then the predators starve. Evolving is how the species defends itself.
- **The story carries it.** Each of these gives the narrator something to tell: the
  region the species cannot reach, the rival at the border, the predator in the
  shallows, the boom and the hunger after it (see "The story").

Decided on 10 Dec 2026, after the owner played the clock: it was not clear how or why to
evolve. Nothing said whether a trait makes the population grow faster, fit the land
better, withstand attacks, attack or hide. The points below answer that. Where they clash
with an older point of this section, they win.

- **Eight stats.** A species has eight stats: **Fertility, Strength, Toughness, Stealth,
  Senses, Speed, Hardiness, Cunning**. Every trait changes them. Nature is vast, so four
  were not enough.
- **Every stat counts in every situation**, with its own weight there. Growth, a fight
  (attack and defence), a predator, a planet event, spreading and moving each have their
  own weights, and no weight is zero: every point evolved helps everywhere, more in some
  places than others. For example, an attack weighs Strength, Speed and Cunning most;
  a predator weighs Stealth, Senses and Toughness most. The exact weights are open for
  playtesting. The first weights, from 1 to 3, are in `data/stats.json` (11 Dec 2026);
  the Species sheet names where each stat weighs 3.
- **The land changes the weights.** In the Deep Caves Senses weighs more, on open
  Plains Speed, in the Volcanic Vents Hardiness. The same fight plays differently in
  different land, so where to live is part of the strategy. Fit to a region is the
  species' stats weighed by that land's weights; it replaces the hidden fit number.
  Opening a land (2 Dec 2026) stays a separate gate: a trait decides whether the
  species can enter a land at all, the stats decide how well it does there.
- **What decides a moment is visible.** The top bar shows no stat values. A species
  sheet shows all eight. Changed on 11 Dec 2026: the top bar is visible on every screen,
  the trees included, so the player can check the stats while choosing a trait.
  Changed on 23 Dec 2026: the stats button is gone, because a tap on the bar itself
  opens the species sheet over whatever screen is open. While a sheet is open the
  shading covers the whole screen, the bar included, and a tap on it closes the sheet.
  Each moment shows the two or three stats that weigh most in it side by
  side, such as the species' Strength against the rival's Toughness, and the rest as one
  small "everything else" number, so the player sees why it went as it did.
- **Rivals attack the species**, not only the other way round, so Toughness and Stealth
  have a job while the player is not the one fighting.
- **Rivals that live differently share the land** (decided 11 Dec 2026, after the owner
  played it: "lot of fights but nature is actually about coexistence"). Two kinds of
  life fight only when they live the same way. A species' niche is its three highest
  stats. Two kinds whose niches share two or three stats are **competitors**: they fight
  for land as before. Two kinds whose niches share one stat or none are **neighbours**:
  they spread into each other's regions without a fight and both live there, each with
  a little less room to grow. Niches change as traits change, so a neighbour can become
  a competitor and fight for the regions they share. Neighbours that share a region for
  a few turns form a **bond**: each gets +1 in the other's highest stat while they still
  share one. The player shapes this through the traits they pick, with no new screen.
- **Traits trade, and the downsides can be big.** A trait raises some stats and can
  lower others a lot: a shell gives Toughness and costs Speed, glass eyes give Senses and
  cost Stealth. With land weights a big downside pushes the species toward the lands
  where it matters little, as specialising does in nature. The tree node shows each
  change, such as "🛡 +3 💨 −2".
- **Ways out of a bad trade**, so a big downside is hard but never a trap:
  - **Replacing:** a new trait takes the place of the old one in the limbs, the food, the gut
    and the energy (27 Dec 2026). A trait of a tree is no longer shed. An answer is, and gives
    back half the EP paid for it, rounded down (decided 13 Dec 2026). Kept mutations cost nothing, so they give nothing back, and neither does a
    branch that faded.
  - **Fading and mutations** belong to the side branches since 23 Dec 2026, see "Groups and
    dangers". The traits of the three trees no longer drift. A mutation is seeded like
    everything else, and the clock pauses for it as for any other choice. A kept mutation
    plays the full-screen moment of the creature (decided 23 Dec 2026, see "The creature").
- **Spread and Move cost no evolution points.** Evolution points are only for evolving,
  so every point is a step on the tree. Spreading is paced by population instead: a
  spread takes part of the source region's population, so a region must grow before it
  can send life on.
- **Osmosis: the species spreads a little by itself** (decided 13 Dec 2026, because
  growing took too much tapping and regions boxed in by the species' own land stayed
  stuck at their cap). Every turn, population flows slowly from fuller regions of the
  species into emptier neighbouring ones it holds, so a boxed-in region passes its
  surplus on toward the edge. Osmosis costs nothing and needs no tap. Since 29 Dec 2026 the
  species claims new land only by its instinct (see "Instinct: the species moves by
  itself"). A rival's full region at the edge still seeps a small group into its
  best-fitting free neighbour (open to that rival, held by nobody, no event announced or
  running there), at most one region every few turns (13 Dec 2026, see "The rules on the
  big map").

- **Map:** the planet's surface as a 2D map of about 20–40 regions (sea, ice, vents,
  lava), generated from the seed.
- **Each turn:** a population grows where its traits fit the region and shrinks where
  they do not. Its size gives evolution points, which the player spends on three
  actions:
  - **Spread:** expand into a neighbouring region that no rival holds, or that a
    neighbour holds (11 Dec 2026).
  - **Fight:** on a region a rival holds, the only action (6 Dec 2026): half the
    population attacks, and the side whose stats weigh more in the region wins (10 Dec
    2026; before, whose traits fit the region better). A tie
    goes to the rival, and losing attackers all die. Before the tap, the button says
    the outcome; a fight the species would lose asks first. Right after it, the map
    says how it ended (#208, #209, #210). The button and the result show the attacker's
    three heaviest attack stats in that land, each against the defender's defence stat
    of the same rank, and the rest of both scores, such as "STR 9 vs TGH 7 · SPD 5 vs
    STL 4 · CUN 3 vs STR 6 · rest 41 vs 38" (#239).
  - **Feed:** choose what the species lives on in a region, such as iron-rich ground for
    iron life or volcanic vents for sulfur life.
  - **Move:** the whole population leaves a region for a neighbour no rival holds.
    The empty region gives no base point and can be lost to others. Spread and Move
    cost no evolution points (10 Dec 2026).
  - **Evolve:** unlock a trait in one of the three trees (see below).
- **Pressure:** seeded planet events (an ice age, a radiation storm, a volcano) change
  the dials of regions for a few turns, so the fit there drops. Native rival species,
  grown from the same seed, compete for space.
- **Planet events** come from the planet: volcanoes only on hot planets or ones rich in
  sulfur or silicon, radiation storms more often where radiation is high. Small
  regional events come every few turns; one big global event (an ice age for the whole
  planet) comes every 20–30 turns. Every event is announced 2–3 turns ahead, with the
  regions it will hit, so the player can plan: flee with Move, stay and suffer for
  pressure points, or evolve a trait that protects in time. Populations that survive
  an event get extra evolution points. Decided on 28 Nov 2026.
  - On the map, a coming event has one orange line around the whole area it will hit, not
    around each hex. An event that hits the whole planet has no line: its banner says it
    (decided 23 Dec 2026).
  - An event shows as its own moving weather over the land, not as a red tint: Dust
    Storm, Radiation Storm, Methane Rain, Volcano, Quake, Drought, Ice Age and Solar
    Flare each have their own look. It lies faintly over the area while the event is
    announced, rolls in when the event strikes and drifts off when it ends. The dots,
    circles and numbers stay clear on top, and a pause stops the weather too. The two
    global events keep the land readable: Ice Age whitens it only lightly, and the wave
    of a Solar Flare is mild (decided 23 Dec 2026).
- **Evolution points** come mostly from pressure, as in nature: a small base from the
  regions the species holds (not its size, which grows too fast), and more from populations that live where they barely fit and
  survive, or that survive a planet event. The player chooses each turn between safe
  growth in good regions and fast evolution at the harsh edges.
- **The rules on the big map** (decided 13 Dec 2026, after the owner found that a lot of
  land paid far too many points). The rules were tuned for about 30 regions; on the map
  of hexes every hex is a region, so rules that pay or act per region are changed:
  - **Base points grow slower than land:** 2, plus 1 for every 5 hexes held.
  - **Surviving an event pays per event,** not per hex: 4 points for each event the
    species lives through, however many of its hexes the event hit.
  - **Pressure points count only the harshest hexes:** each skip, only the few hexes
    that earn the most pressure pay it.
  - **Move reaches farther:** the whole population of a hex can move several hexes,
    over open land no rival holds, so it can still leave an event that covers hundreds
    of hexes.
  - **A Spread settles a small patch:** the group that spreads shares itself between
    the hex tapped and a few free hexes next to it.
  - **More rivals, and they osmose:** the number of rivals grows with the map, and
    rivals spread a little by themselves by the species' osmosis rule.
- **Instinct: the species moves by itself** (decided 13 Dec 2026, because tapping Move
  and Spread hex by hex is too much on a map of 2,560 hexes). The population acts on
  its own, and how it acts comes from what it is and what it has lived through, not
  from a tier number:
  - **The traits shape the instinct,** by the tree's bands. Senses decide how far the
    species notices things: an event coming, good land, a rival. Body decides how far
    and how fast it travels by itself. Metabolism decides what land it looks for, such
    as warmth, water or food. Two species with as many traits act differently: one
    with keen senses flees early, one with strong legs roams far.
    On the three trees (decided 25 Dec 2026), the height of a tree sets the numbers:
    the instinct notices land 2 hexes away plus 1 for each Senses level, so 2 to 7 hexes
    (at most 8). The species claims 1 hex a skip, plus 1 for each 3 Body levels, so 2 from
    Body level 3. Answers do not count, since they belong to one group and not to the
    species. See "How a tree grows" for
    the height. A rival reads its own trees.
  - **It learns from experience.** Each kind of event it survives teaches it that kind,
    so the next time it moves away before the event strikes. Losses to a rival teach
    it to keep away from that rival. This is the species' memory, and the story tells
    it ("They remembered the last storm").
  - **The species always expands, by itself** (owner, 29 Dec 2026). There is no Head here
    and there are no moods. Until then the player could point at a hex or pick Expand,
    Settle or Hold, but pointing did not work well, and the owner never used Settle or
    Hold. The player steers by what the species evolves, by the answers to dangers and by
    the fights.
  - **The Move and Spread buttons go.** Instinct replaces them; there is no tap
    to move or spread a single hex.
  - **Rivals move by the same instinct,** shaped by their own evolution: their traits
    and what they have lived through.
  - **Left out for now:** a large, dense population acting as a swarm.
- **More points, more often** (decided 12 Dec 2026, after the owner felt too few points
  came, above all at the start, and that they came in lumps every 1,000 years):
  - **Paid every step.** Points are paid at each 250-year step, not once per 1,000-year
    skip. The total per skip stays the same.
  - **Records.** The first time the species' total population passes 1k, 2k, 5k, 10k,
    20k, 50k, 100k, 200k, 500k or 1M, it gets 3 points. Each mark is about double the
    last, so this source flattens fast.
  - **Sparks.** Now and then a spark appears on a region the species holds: about one
    per 1,000 years. A tap collects it for 3 points, or 5 on a region where the species
    barely fits. A spark fades after 1,000 game years, so it waits while the game is
    paused. The seed places sparks, so the same seed gives the same sparks.
  - **Points fly to the bar.** When a region earns points, the number floats from it to
    the points on the top bar, with a colour for each source (base, pressure, event,
    record, spark), so the player sees where the points come from.
- **Skill tree:** evolution happens on three trees, see "Evolution: three trees" below
  (decided 23 Dec 2026). Every new game plays on them since 24 Dec 2026. The old skill
  tree, its screen and the Debug switch "Three trees" are removed since 25 Dec 2026.
- **Goal:** survive. Chapter 1 has no target to reach; the game shows how the species
  is doing and ends when its life dies out. The end goal of the whole game is to
  dominate the universe. How chapter 2 opens is still open (decided 29 Nov 2026).
  Chapter 1 keeps running afterwards.
- **Into chapter 2:** the groups alive at that point that differ most become the peoples of
  chapter 2, each with its own answers and so its own tech. Two peoples from one seed may work
  together or fight.

## Evolution: three trees

Decided on 27 Dec 2026, when the owner approved the playable sketch ("this sketch feels quite
good now, I think it's time to build it"): https://claude.ai/artifact/4fvrtf5zbJZ5yDewi1TxdB,
with a copy in `research/growing-sketch.html`. The owner wanted more choices, and a body that
visibly grows one thing out of another.

This replaces, from the design of 23 and 24 Dec 2026 (copy in `research/evolution-sketch.html`):
the three dealt paths of five steps in each tree, one choice per step, crossing to a neighbour
path, the deal of 36 paths by planet and seed, the Hands rule, and shedding a trait of a tree.
All traits of those paths stay in the game, under the new rules; Gliding Fins became Gliding Folds. Since 28 Dec 2026 every new game
plays on the new trees, and the Debug switch is gone (issue #688).

### How a tree grows

- **The animal is the skill tree.** Each of the three trees is a set of parts of the animal:

  | Tree | Parts |
  |---|---|
  | Body | front limbs, back limbs, skin, head, tail |
  | Senses | eyes, ears, nose, feelers, voice and glow |
  | Metabolism | food, gut, energy, breath |

  Breath moved from Body to Metabolism on 28 Dec 2026: like food, gut and energy, it is how
  the body runs. A species whose first trait is a breath trait stays a drop, as with food.

- **A trait grows from another trait.** Each trait names the traits it grows from, and holding
  any one of them opens it. Some traits are open to every animal. `data/part_traits.json` is
  the full list: 239 traits with their parts, what they grow from, what they do, their stats,
  abilities and conditions.
- **Bridges.** A trait of another part, or of another tree, can open a trait, so the three
  trees belong together: what the species eats opens a skin, a skin opens an organ. Legs never
  open arms. Four Wings, Sky Wings and Tool Hands open nothing outside their limbs.
- **One at a time or side by side.** The front limbs, the back limbs, the food, the gut and the
  energy hold one trait each, and a new one takes the place of the old. All other parts collect
  traits, except these families, where a new one takes the place of the old:
  - Night Eyes, Hawk Sight, Shaded Eyes, Star Sight, Prism Eyes, Mirror Eyes, Light Weaver
  - Big Ears, Turning Ears, Fan Ears
  - Wide Nostrils, Long Trunk, Star Nose
  - Long Whiskers, Feather Feelers, Long Feelers
- **The first limbs grow at both ends** when the trait fits both. After that each pair of limbs
  goes its own way.
- **A part of the Body is fully grown after five traits, and so is breath,** since breath traits
  add up. Senses and the other parts of Metabolism can change for ever.
- **Food, gut and energy fit together.** A gut must suit the food, and energy needs a gut. When
  the food changes and the gut or the energy no longer fits, it stays but gives no stats and no
  abilities, and that part may start over from the traits open to every animal.
- **The planet decides what can grow.** A trait can need a sea, cold, heat, light, darkness, thick
  air, weak or strong gravity, or a rock such as copper. A sea is water, ammonia or methane; a
  sea of molten rock has its own swimmers. A planet's special traits appear only there, so what
  makes the planet special shows in the animal.
- **The starting drop gives a head start** (see "The creature"). Each body plan has a few traits
  open from the first choice, and more that open once it holds a Body trait. No body is shut out
  of anything: every body can grow everything in the end.
- **Costs:** the first trait in a part costs 3 EP, then 6, 10, 16 and 25, and 25 for each one
  after. Every trait the species has ever grown, in any part, adds 2 EP. Set on 28 Dec 2026
  (issue #688), down from 5, 10, 20, 35, 60 and 5: with the old prices half the games of the
  balance players died out before turn 100, as they could not grow traits fast enough. An answer to a danger
  costs 10 EP, and 25 more for its second level.
- **A trait is never shed.** It goes only when another takes its place, and gives no EP back. An
  answer can still be shed for half its EP, rounded down, to make room.
- **The height of a tree** is one level for every two traits held in it, rounded up, and at most
  5. The places for answers and the instinct read it.
- **The Spark of Mind** costs 420 EP and has four needs. It cost 150 EP until 28 Dec 2026, when the
  traits became cheaper (issue #688). With the cheaper traits, the best balance player reached it
  at a median of turn 58 when it cost 220 EP and turn 67 at 320 EP. At 420 EP the median is turn
  73 and the first Spark comes at turn 54, so none comes before turn 40. It has its own tab, which lists them and
  how far the species is:
  1. something to hold with, such as Pincers, Sucker Arms, Climbing Hooks, a Long Trunk or Tool
     Hands (ability `hold`);
  2. four senses: four traits held in the Senses tree;
  3. a late sense, such as Star Sight, World Hearing or Mind Touch (ability `late_sense`);
  4. a late energy, such as Ageless Blood, Star Blood or a Furnace Heart (ability
     `late_energy`).

  Until chapter 2 is built, evolving it ends chapter 1 with the book.
- **Something can always grow.** On every planet, with every drop, at least one trait is open
  until the Spark of Mind is in reach.

### Groups and dangers

- **A group is everyone of the species in one biome.** All groups share the three trees.
  Each group has its own side branches, so its stats are the trees' plus its own.
- **The groups are the kin split** (owner, 24 Dec 2026). Each land's dangers call for other
  answers, so the groups grow apart region by region. No card asks the player to choose one
  line and lose the other.
- **A danger opens gold branches.** When a danger comes to a group, each tree sprouts one
  gold side branch: an answer to it. The player may take one, two or all three, or none. An
  answer counts only for that group. Branches not taken wither when the danger has passed.
- **An answer has two levels.** The second opens when the same danger comes again. Each
  level cuts the harm of that danger by 20%, up to 80%.
- **Room is limited.** A tree has one place for an answer per level of its height. The
  groups share these places, so a low tree can answer little.
  The same answer in two groups is one branch and takes one place, but each group pays for it.
- **Which danger is which:**

  | Danger | Comes from |
  |---|---|
  | Hunters | a predator that eats from the group three stretches in a row |
  | Storm | Dust Storm, Quake |
  | Cold | Ice Age, Methane Rain, or living where it is too cold |
  | Heat | Volcano, Solar Flare, Radiation Storm, or living where it is too hot |
  | Famine | Drought, or living where there is too little food |

- **Fading:** when its danger has stayed away for three stretches, a side branch fades. The
  story and the tree announce it one stretch before. A branch never fades while the group
  needs it to live in its land.
- **Mutations** offer a group an answer for free, also one that no danger called for: Keep
  it or Let it go.
- **Moving:** whoever joins another group takes on that group's answers. The first ones in
  an empty biome bring the answers of the group they left. A group with nobody left loses
  its answers.
- **Into chapter 2:** the groups that differ most can become different peoples. Until then
  they are one species.
- **Rivals** grow on the same trees, and dangers open branches in their groups too. They
  have no points: a rival grows one trait or one answer every six stretches, with its own
  starting drop. It never evolves the Spark of Mind. Before, a rival
  never evolved.
- **A stretch** is one skip of 1,000 years.
- **The game ends** when the last group dies.

### Getting there and living there

A land asks two questions, and different traits answer them. So wings open many lands, but
they do not make a species at home there.

| Land | To get there | To live there | The branch its hardship opens |
|---|---|---|---|
| Plains | walk, climb, glide or fly | anyone | — |
| Highlands | climb, glide or fly | stays warm or stands thin air | Cold |
| Dust Desert | walk, climb, glide or fly | lives on little | Famine |
| Shallows | swim | anyone | — |
| Open Sea | swim | anyone | — |
| Ice Sheet | walk, climb, glide or fly | stays warm | Cold |
| Volcanic Vents | walk, climb, glide or fly | stands heat | Heat |
| Lava Field | walk, climb, glide or fly | stands heat | Heat |
| Deep Caves | climb or dig | finds its way in the dark | Hunters |
| Crystal Spires | climb, glide or fly | stands heat or eats light | Heat |

- **They may go where they cannot live.** They arrive, no young are born, and the group
  slowly dies back. The hardship opens the gold branches that would let them stay.
  On their own they only go where they can live; the player can send them further.
- **The home biome is always open,** and life can always live there.
- **Water between lands:** Gliding Folds and other gliders cross one hex of it, Four Wings up to three, Sky
  Wings any distance. When the species loses its wings, the groups across the sea live on,
  and nobody new crosses.
- **A trait can be useless in a land.** In the Deep Caves these change no stat and
  give no ability: food that is only light, wings and gliders, and all eyes except those that
  find their way in the dark.
- **A test plays every drop** on every kind of planet. It fails when a species has nothing left
  to grow before the Spark is in reach, when the Spark cannot be reached, when a harsh land has
  no answer that lets a group stay, or when a flyer is stopped by land.

### The traits

- Each trait raises one stat most, may raise a second a little, and lowers a third. A trait open
  to every animal raises its first stat by 2 and lowers by 1; every other trait raises by 4 and
  lowers by 1. The second stat rises by 1. The balance runs may change these four numbers. Set on
  28 Dec 2026 (issue #688), from 3 and 2 for the other traits: a stronger trait keeps more
  species alive past turn 100.
- Eleven Metabolism traits changed their second or lowered stat on 29 Dec 2026 (issue #688). In
  the balance runs, a player that grows Metabolism first died before turn 100 in 23 of 60 games,
  every time from a planet event, most often an Ice Age. Its traits kept Fertility and Hardiness
  low, the two stats that count most against events and for growth. Lives on little now raises
  Toughness a little and lowers Speed. Drinks the stinging sea lowers Stealth, Feeds on the rays
  lowers Strength, and Melts bones and shells lowers Cunning, none of them Fertility. Fast food,
  light body lowers Strength; Stays awake in the cold and Strikes and is gone lower Stealth, none
  of them Hardiness. Catches small, quick food raises Fertility a little and lowers Cunning, not
  Toughness. Eats salt and soft stone also raises Fertility a little. Waits for the storm and Eats
  whole trees also raise Hardiness a little. Deaths fell to 15 of 60.
- An answer raises its stat by 2 per level and lowers nothing.
- A test checks the list: every trait can be reached from an animal with no traits, and every
  trait it grows from exists.

### The answers

Nine answers got new names on 27 Dec 2026, since a trait now carries the old name or a close
one: Thorn Shell, Watch Eyes, Burning Bite, Winter Down, Deep Down, Quick Warmth, Fat Belt, Double
Belt and Pale Skin. What they do did not change.

| Danger | Tree | Level 1 | Level 2 | Raises | Abilities at level 1 | Abilities at level 2 |
|---|---|---|---|---|---|---|
| Hunters | Body | Hard Shell | Thorn Shell | Toughness | – | – |
| Hunters | Senses | Watch Eyes | Echo Clicks | Senses | finds its way in the dark | finds its way in the dark |
| Hunters | Metabolism | Poison Bite | Burning Bite | Strength | – | – |
| Storm | Body | Dust Plates | Storm Anchor | Toughness | – | – |
| Storm | Senses | Storm Sense | Storm Eyes | Senses | – | – |
| Storm | Metabolism | Dust Filter | Held Breath | Hardiness | stands thin air | stands thin air |
| Cold | Body | Winter Down | Deep Down | Toughness | stays warm | stays warm |
| Cold | Senses | Heat Pits | Snow Sight | Senses | – | – |
| Cold | Metabolism | Quick Warmth | Lava Belly | Hardiness | stays warm | stays warm, stands heat |
| Heat | Body | Pale Skin | Heat Shield | Toughness | stands heat | stands heat |
| Heat | Senses | Cooling Ears | Shade Sense | Senses | stands heat | stands heat |
| Heat | Metabolism | Water Store | Salt Blood | Hardiness | stands heat, lives on little | stands heat, lives on little |
| Famine | Body | Fat Belt | Double Belt | Toughness | lives on little | lives on little |
| Famine | Senses | Trail Nose | Far Scent | Senses | – | – |
| Famine | Metabolism | Long Sleep | Endless Store | Hardiness | lives on little | lives on little |

### The words

- **Every trait has its own handwritten text** (decided 23 Dec 2026, replacing the
  descriptions put together from a part and a material, 14 Dec 2026). The old texts describe
  parts the game no longer draws.
- **Two texts per trait.** The journal note, one or two short sentences in the narrator's
  voice, tells what the player sees on the creature and why life went that way. The plain
  line under it says what the trait does, such as "Swims to new shores".
- **The note matches the picture.** It names only what the creature's drawing shows, on all
  four body plans: no "four legs" when a coil has a row of little feet.
- **No game words, no real animals, no real science.** Answers name their danger, since a
  danger called for them. The note does not repeat the trait's name.
- Examples of the tone:
  - Tool Hands: "Their hands had nothing left to carry. One of them picked up a stone and
    did not put it down."
  - Sun Sail: "At dawn a great skin opens on their backs and turns with the light. They eat
    standing still."
  - Winter Down: "The cold took the thin-skinned ones first. What is left wears its winter
    all year."

### How it looks

The sketch settles how the trees work, not how they look. The game keeps its own look and
feel (owner, 23 Dec 2026: "don't forget to keep a look and feel of the game"), and its creatures
stay painted as they are today (owner, 27 Dec 2026).

- **Tide glass and the planet's tint,** as on every other screen: dark glass with two foam
  lines, Outfit, the X at the top right.
- **One page that never scrolls up or down** (decided 28 Dec 2026). It replaces the tags and
  the lines around the creature, which pointed at the wrong places, and the long page. The
  sketch the owner approved: https://claude.ai/artifact/Fjx5nbvy3wBMYBq4oqnz8h, with a copy in
  `research/evolve-screen-sketch.html`.
- **The screen:** the group's creature and its land fill the whole background, and the
  controls float over it as glass. From top to bottom: the bar with the year and the points;
  the tabs Body, Senses, Metabolism and Spark; a free gap where the creature stands, with
  an upright zoom bar at the left and the answers at the right; the parts of the open tree, three in a row, each with its name
  and how many traits it can grow now; and the traits of the chosen part. One part is always
  chosen.
- **No panel with the land and no ‹ › between the groups** (29 Dec 2026). The page opens on the
  group that has an answer waiting, the home group first, and otherwise on the home group. A tap
  on an answer shows the animal of that answer's group.
- **The zoom bar** (29 Dec 2026) goes from a little further out than the whole creature, 0.7
  times, to 3 times as close. It zooms towards the chosen part. When a tap makes the view glide,
  the bar moves along.
- **Small borders and small buttons, so that the creature has room** (29 Dec 2026): 12 px free
  at the sides and the bottom, 16 px at the top or the height of the phone's notch. The part
  buttons are 64 px high, with name and number on one line, and the other buttons 72 px. This
  is under the 88 px of the other screens; a part button's tap area reaches 4 px past it.
- **The traits are tiles that scroll sideways,** in two rows. A tile shows the creature
  wearing the trait, close up on what the trait changes, and the name. The last tile in view is
  cut off, so the player sees that there are more.
- **No lines and no tags.** A tap on a part or a tile makes the view glide to that place on
  the creature. A tap on the creature glides between the close-up and the whole creature. Close
  up, the creature may reach behind the glass. The close-up shows the area, not the part alone
  (29 Dec 2026): for feelers or eyes the whole head, for legs the lower body, for a tail the
  rear. By itself it never comes closer than 1.6 times the whole creature; only the zoom bar
  goes closer. The view finds the place from the drawing
  itself, never from a list of positions typed by hand: Listening Feet are ears that sit on
  the feet.
- **A tap on a tile tries it on:** the large creature wears it, and the trait card takes the
  place of the tiles, with arrows to the next and the previous trait of the part and a way back.
  The trait card keeps its approved look (11 Dec 2026): the frame and icon in the colour of the
  kind, the journal note in italics, the stat chips with the value now and after, and the
  button with the cost in its gem, which turns red when the points fall short. It also says:
  - why the trait is open: "Grows from Fins", "Because it has a Gas Belly", "Open to every
    animal" or "Because of its coil body";
  - what it takes the place of;
  - what changes on the map: lands it opens, and lands it closes;
  - what it opens next, tree by tree.
- **An empty part says why:** "First choose what it eats.", "First it needs a food and a gut.",
  "This part is fully grown." or "Nothing grows here now. Another part may open it."
- **Gold is a glow** around the tab, part and tile that help against a danger of the group
  shown, and around a tab with an answer that any group can take. When no open trait helps yet, one line names the shortest way: "A way there: A → B → C".
  The grow button stays the only button filled with gold.
- **Answers** stand on the open tree as gold glass pills at the right of the gap: those of all
  groups, each with its name and, under it, the land of its group (29 Dec 2026). The places
  that are left stand over the tiles, beside the price.
- **Evolving** goes straight to the full-screen moment of the creature (23 Dec 2026). Only
  the Spark of Mind plays its soft round glow.

## The creature

Decided on 22 Dec 2026: the game draws the species. The picture shows a typical member, since
the player still guides a population. The sketch the owner approved:
https://claude.ai/artifact/3dtAQKbdMwpTbhtyiSYFwU, with a copy in
`research/creature-sketch.html`.

- **The three trees build it.** Code puts the creature together from the traits the
  species holds on its three trees, with no image files. The same seed and the same traits give the same creature on
  every device. The player never builds or shapes it by hand; they only choose traits.
- **Style: Painted.** Soft light from the top left, brush marks and no outlines, like the
  land on the map. The planet gives the colours (changed on 23 Dec 2026; before, the traits'
  material did).
- **Each trait kind has its own job in the drawing:**
  - Body changes the limbs, the shell and the tail.
  - Senses change the eyes, the ears and the feelers.
  - Metabolism changes the belly, the glow, the skin pattern and the build: a hunter is
    lean and striped, an ore gut hangs heavy with metal flecks, hot blood shows as bright
    veins. Metabolism parts that sit on the outside, such as gills, roots or a fat hump,
    are drawn as parts.
- **A step changes the form, not only the size.** A higher step makes a part more elaborate
  or adds a new one. A part gets bigger only when the trait is about size.
- **Each part of the Metabolism has its own place** (27 Dec 2026): the food shows on the mouth
  and the face, the gut on the belly, and the energy as glow, veins and colour over the whole
  body. So one of each shows in full and they do not pile up. Breath collects traits, and all of
  them show: gills, vents and air sacs sit on the outside (28 Dec 2026).
- **New drawings** (decided 23 Dec 2026, after the owner called the old ones "ungodly
  awful"). The creature becomes one soft body: its parts blend into each other and are lit
  together, instead of flat shapes laid on top of each other. The approved drawings are in
  the sketch of "Evolution: three trees".
  - The style stays Painted, as above, and the planet and the land the group lives in give
    the colours.
  - It is painted once for each change and then kept as a picture, so it costs nothing while
    nothing changes. On the owner's phone one painting took 88 ms in the browser.
  - Nature lends ideas: a walker rises step by step until it stands upright and its hands are
    free, humps carry water, a crawler has eight legs. The creatures stay made up.
  - Each group shows its own answers, so the group in the cold wears its coat and the others
    do not.
- **Before any trait it is the seed of life:** a small, clear, wobbling drop with a glowing
  core, with no eyes, limbs or mouth.
  - The seed picks its outline, such as round, long, lobed or flat, and what floats inside.
    The planet gives the colour.
  - Everything else is earned. The first Senses trait gives it eyes or feelers, the first
    Body trait fins or a shell, and the first Metabolism trait changes the core and the
    belly. A species with no Senses trait stays without eyes.
  - A head and a tail are earned too (29 Dec 2026). Limbs give a body with limbs and nothing
    more. The head comes with the first Head trait and the tail with the first Tail trait.
    Until then eyes, ears and mouth sit on the front of the body, as they do on the drop.
  - Having no eyes is a normal way to evolve (decided 23 Dec 2026). A Senses trait that is
    not an eye, such as whiskers or a horn, gives no eye on the side. Its own part must be
    big and bold enough to see at first glance, from step 1.
  - The core stays as a faint glow in the chest up to the full height of the Metabolism tree.

- **The starting drop decides the body plan,** so two species with the same traits still look
  like different animals. Until its first Body trait the species stays a drop; that trait
  turns it into its plan.

  | Drop | Body plan |
  |---|---|
  | Round | Walker: a trunk on legs or with fins, with the head in front and the tail behind once it has them |
  | Long | Coil: a long body that lifts its front |
  | Lobed | Star: arms around a middle, with no front or back |
  | Round, and it floats | Bell: a dome that hovers, with limbs trailing below |

  - These four come first. Later ones: the Stalk from an upright long drop, the Glider from
    a flat drop, and the Colony from many beads. Until then the seed picks no such drop.
  - The same trait lands differently on each plan. Legs are four strong legs on a walker, a
    row of little feet on a coil, the arms of a star and the trailing limbs of a bell. A
    shell is a dome, a chain of plates or a cap. Eyes sit on the head, or on the front of the
    body while there is no head, or look out all around a star and a bell.
  - The seed also varies the proportions: thick or thin, long or short, one big eye or
    several small ones.
  - A trait can bend the plan: a coil that gets wings lifts its front half off the ground.
- **The game shows it in two places, both as wide as the phone,** so that it never gets too
  small: a picture at the top of the species sheet, and a full-screen moment after each
  evolution, where the old form changes into the new one and a tap continues. A mutation
  the player keeps plays the same moment, over the map (decided 23 Dec 2026). It is not on
  the map. Since 27 Dec 2026 the trees also show it, large and on each trait card. The last page of the book may follow later.
  A tap on the picture in the species sheet shows the creature alone on the full screen,
  where the player can turn it on every axis (owner, 27 Dec 2026): one finger turns it, two
  fingers zoom, move and roll it, and a double tap brings the first view back. Before, one
  finger moved it.

## Chapter 2: civilization

Decided on 12 Dec 2026, when the owner took chapter 2 off hold to design it.
- **The Spark of Mind opens it.** A capstone trait of chapter 1,
  the Spark of Mind, needs something to hold with, four senses, a late sense and a late energy (27 Dec 2026,
  see "Evolution: three trees"). Evolving it opens
  chapter 2, so the player chooses when, and evolution stays the way in. This answers
  "how chapter 2 opens" (left open on 29 Nov 2026).
- **Same map, new layer.** Chapter 2 plays on the chapter 1 hexes, under the same
  clock. The people found camps, which grow into villages and then cities, drawn as a
  new layer of marks. Chapter 1 keeps running underneath on the same map.
- **Three ideas per era.** Each era the people get three ideas to pick one from. The
  seed draws them from what the body allows times what the land offers: living by the
  vents with heat-sensing gives forging; blind with vibration-sensing gives drums, and
  later sonar. What the animal holds with shapes its tools: Tool Hands, Pincers, Sucker
  Arms, Climbing Hooks and a Long Trunk each lead to different ones. The narrator tells
  each discovery. Until 29 Dec 2026 this said "no hands gives tools held in the mouth, or
  tamed animals", but the Spark of Mind needs something to hold with, so an animal with
  only legs never reaches chapter 2.
- **Glass needs mastery of heat** (owner, 29 Dec 2026: "Glass without forging sounds
  stupid"). Most peoples learn Forging or fire Clay Pots first, and either one opens Glass.
  An animal whose body stands great heat, such as one with a Glass Hide, shapes glass by
  hand where the land is hot, at vents or lava, and needs neither. Feeling heat is not
  enough: it warns of a burn but does not stop it. Two ways mean that a planet with no hot
  land near the people does not close the road to the telescope.
- **The player sees ideas coming.** Why: the owner feared a random draw would make the
  player feel out of control. Since land and body decide the draw, the player steers it
  by what the species evolves and by the idea picked each era, and the game shows that
  ahead: a tapped hex says what living there could bring ("Living here could bring
  forging"), and a trait names the ideas it opens ("Opens: sonar, drums"). How this
  is shown on screen comes later: mechanics first, and the GUI gets its own rework.
- **The people spread by themselves** (owner, 29 Dec 2026, after two scribbles in which the
  player tapped each hex or pointed the way: neither works on a big map). They settle
  sooner on land that can still teach them something. With boats they also cross the sea.
  The player's part is the pick of one idea per era and what the animal becomes.
- **The people learn to build against catastrophe** (owner, 29 Dec 2026). The
  scribble shows how, as a first version: trouble strikes a whole region of the map, with a
  warning before it. Ideas protect in three steps against storms and in three against
  hunger, and each step loses fewer homes. After a bad hit, one of the next ideas helps
  against that danger.
- **The goal is to leave the planet.** How a species reaches the sky depends on its
  body: a sighted species builds telescopes and rockets, a listening species hears the
  stars and grows a living ship, a light-eater sails on starlight. That way out is the
  gate into chapter 3, so every species gets there differently.
- **Chapters 1 and 2 feed each other** (decided 12 Dec 2026). The rules stay few.
  - People are the population: a camp is founded only on a hex with enough population,
    and grows into a village and a city only as that hex's population grows. A starving
    hex shrinks its town.
  - No stockpile: land decides which ideas can come and how towns grow. There is no
    wood, stone or gold to count or spend, so there is no economy screen.
  - Events, predators and rivals still come from chapter 1, and now hit towns too.
  - Traits still evolve, more slowly, and a new trait can open new ideas.
  - Ideas work like traits: they change the same stats under the same rules (farming
    raises the food fit, walls the defence, boats let the people cross water, medicine
    the lifespan), and chapter 1's rules play it out.
  - Predators leave a settled hex, and rivals find it harder to take.
  - Civilization changes the land for good, for better and worse: farms turn forest
    into plains, mines poison a hex, and a town too big for its land drains it until
    its population starves. Planet events change the map for good too (see "World
    generation").
- **Peoples from one seed meet as kin** (decided 12 Dec 2026). This answers "how peoples
  from one seed meet" (raised 12 Dec 2026).
  - Kinship sets the mood: the more traits two peoples' bodies share, the friendlier they
    start. Groups whose answers to dangers differ most start wary.
  - The first meeting is a choice card with named answers, such as *Welcome them*, *Keep
    apart* or *Drive them out*, and the narrator tells it. There is no diplomacy screen.
  - What follows uses rules the game already has. Ideas cross a border only when the
    other body can use them (a listening people can take forging, never telescopes).
    Peoples still alike can merge and pool towns and
    ideas. Peoples at war fight town against town under chapter 1's fight rules.
  - An alliance opens new possibilities: allied peoples get ideas neither could reach
    alone, made from both bodies, up to a shared way off the planet (a sighted and a
    listening people that both see and hear the stars).
  - The player plays one people and chooses which group that is. The
    other kin peoples are run by the game, like rivals but related. That keeps the
    controls one people deep, which suits a phone.
- **What holds a people back** (owner, 29 Dec 2026). Four things slow the spread. The
  player never moves an army, but only picks ideas and answers cards.
  - Land: ice, high hills and open sea stop the people until an idea or a trait opens
    the way, such as Boats.
  - Their own size: land far from any big town is held loosely. In a hungry year it
    breaks away first and can become a new kin people, so a people that grows too fast
    creates its next rival.
  - Other peoples: they spread by themselves too. Where two peoples touch, a border
    forms and both stop.
  - War, which starts at a border.
- **War is one card, and then it plays by itself** (owner, 29 Dec 2026).
  - Peoples that live the same way want the same land, and very different ones share it,
    as competitors and neighbours do in chapter 1.
  - A tense border gives a warning and one card: *Hold the border*, *Push into their
    land* or *Offer peace*. The player can start a war only through a card: this one, or
    *Drive them out* at the first meeting. There is no attack button.
  - The war runs over the era, and the border moves hex by hex. Bodies and ideas decide
    it: Walls hold, Forging pushes, Drums call help sooner.
  - Losing costs land, never the game. The home stays safe, and one of the next ideas
    helps against that enemy.
  - Winning has a price: taken towns stay restless for a while. A taken town can teach
    one of its ideas if the player's body can use it.

## Tech from biology

The species' biology decides which tech it can invent. Example: life from a dark
methane sea senses the world through vibration. Its civilization builds with sound,
never invents glass or telescopes, and finds other planets by listening instead of
looking.

A simple way to build it: tag every tech with the traits it needs ("needs sight",
"needs hands", "senses vibration"). The game shows each species only the techs its body
can reach. Different biology gives a different tree, and new traits from chapter 1
unlock new branches in chapter 2.

## Rivals

Other kinds of life evolve on other planets by the same rules as the player's. In
chapter 3 the player meets them, fights them and adapts to their worlds.

## What makes it different

Based on the market research in [market-research.md](market-research.md):

- No game found combines a random starting chemistry, rivals that evolved elsewhere by
  the same rules, and a universe-conquest endgame.
- No game found generates a civilization's tech tree from its biology. Galactic
  Civilizations IV players have asked for it.
- Earlier layers that stay alive and keep mattering. Spore's stages don't.
- Deep strategy evolution games are on PC. Mobile evolution games are mostly idle
  games (Cell to Singularity) or narrow in scope (Plague Inc.).

## Risks

- **Scope.** Three GUIs are close to three games. Thrive has been in development for
  over ten years and has finished one stage of nine.
- **Learning curve.** Three control schemes on a small screen. Chapter 1 could double as
  the tutorial.
- **Random start.** A brutal first planet can make mobile players quit in minutes. The
  safety rules above address this.

## Open questions

- Chapter 1 details: how many regions, how many evolution points per turn, how a fight
  is decided, and how the groups that become peoples in chapter 2 are chosen.
- How do war, rivals and the endgame work in chapter 3?
- Which text-to-speech service and which voice? The Claude app's voice reportedly comes
  from ElevenLabs. The owner picks the voice by ear. Raised on 29 Nov 2026.
- How does the game make money?
- Final name. Checked on 28 Nov 2026:
  - **Seedborn** (current working title): no game with this exact name found on Steam,
    itch.io, the App Store or Google Play. Similar spelling: "Seedborne Soldiers"
    (Steam auto-battler, early access) and "Seedborne" (pen-and-paper journaling game
    on itch.io). A trademark search (EUIPO, USPTO) is still needed before launch.
  - **Seedfall** (dropped): taken on Steam by Magic Coffee Games, a cooperative idle
    RPG with alien fauna, expected in 2027. Cygames also has "Where the Seeds Fall".
