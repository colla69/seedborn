# Market research

Web research from 28 Nov 2026. Each section answers one question about how original the
idea in [concept.md](concept.md) is.

## 1. Games about evolving life from a cell to the stars

The broad idea already exists.

| Game | What it does | Notes |
|---|---|---|
| Spore (2008) | Cell → creature → civilization → space | The benchmark. Reviewers called the evolution shallow, and each stage disappears once you move on. |
| Thrive | Open source, scientific, procedural evolution of rival species ("auto-evo") | PC only. 1.0 came out in Dec 2025 and finished the microbe stage, the first of 9 planned. |
| Planetary Life | Strategy: seed simple organisms and guide them to civilization | Early access. Closest to "the player is life itself". |
| Elysian Eclipse | Amoeba to space travel on procedural planets | Sandbox |
| Planet Complete | Create and evolve life on each planet of a procedural universe | Incremental game, in development |
| SimEarth (old) | Nurture a whole planet's life toward intelligence | Same "you are life" view |
| Cell to Singularity | Idle/clicker through evolution to space | The big mobile player, shallow strategy |
| Plague Inc. | Evolve a pathogen strategically | Proves that evolution strategy sells on mobile |

### Thrive in short

- The player is one species and steers a single cell in real time.
- Between generations the player spends mutation points in an editor to add or remove
  parts (organelles, flagella, membranes).
- The game models real Earth biochemistry (glucose, ATP, oxygen).
- The other species evolve on their own through a population simulation across a map
  of patches.

To stay clearly apart from Thrive and Spore, avoid piloting a single creature and a
part-by-part body editor.

## 2. Games with non-carbon or alien biochemistry

All the evolution games above assume Earth-like, carbon-and-water life.

| Game | What overlaps | What's different |
|---|---|---|
| The Fermi Paradox (Anomaly Games) | Guide up to ten species from single cells toward space and decide whether they meet | Narrative choice game, not conquest. PC. |
| Andromeda: Evolving Life (solo dev, itch.io) | Truly alien life: plasma life in stars, life on neutron stars | Early simulation you watch, not strategy. No release date. Last devlog found: Sept 2024. |
| Stellaris | Rival species, some non-carbon (rock and machine species), galaxy conquest | Species are picked at the start, not evolved |

Science on alternative biochemistry, useful as inspiration even for an arcade game:

- **Water + carbon:** flexible, Earth-like.
- **Ammonia:** cold worlds. Chemistry runs slower, so life would evolve more slowly.
- **Methane lakes** (like Titan): very speculative.
- **Silicon:** weaker bonds, so complex life is harder. Scientists rate it unlikely.

## 3. Games where biology shapes the tech tree

No game found generates a civilization's tech tree from its biology or senses.

| How it works | Games |
|---|---|
| Same fixed tree for everyone | Civilization, Civilization: Beyond Earth |
| One master tree, varied per species | Master of Orion (random subset per race), Galactic Civilizations IV |
| Hand-made tree per species | Sword of the Stars ("Xenotech") |
| Semi-random research | Stellaris (pick from 3 semi-random techs), Star Zeal |
| Creature traits shape civilization | Spore (shallow: diet decides military, trade or religious), Evolution: The Game of Intelligent Life (1997) |

On the Galactic Civilizations IV forums, players have asked for a unique tech tree per
species based on its biology. A big studio hasn't built it yet.

## 4. Games that tell the story of your playthrough

Web research from 29 Nov 2026, for the idea that the game narrates each turn and leaves
a book of three chapters at the end.

No released game found makes a book of the playthrough its core. The parts exist apart:

| Game | What it does | Notes |
|---|---|---|
| Civilization VII | "Emergent narrative" events that react to your game | During play only, no write-up at the end |
| Humankind | Nothing yet | Players asked on the forum for a storybook of their game, to reread and share |
| Field of Glory: Kingdoms | Marketed as "write the history of your kingdom" | Its sample chronicle is a press release, not a game feature |
| The Fallen Chronicles | Logs every big choice in the realm's chronicle | Small indie game, unclear if it gives a finished story |
| RimWorld, Dwarf Fortress | Systems that make stories; Dwarf Fortress has a legends mode | Players tell the stories themselves |
| Wildermyth | Written story pieces whose cast comes from play | The closest model: authored text, filled by the run |
| Evolution: The Video Game | Darwin as a guide, a story mode | The only evolution game found with narration |

Players already write these books themselves. Fans of strategy games write "After
Action Reports", the story of one game, and PC Gamer printed a Crusader Kings chronicle
in parts.

**What the design writing agrees on.** Players love stories that come out of their own
play. Such stories make the game replayable, and the player feels the story is theirs.
The known risk: systems alone often make no story worth reading. Wildermyth avoids it
with handwritten pieces that play fills in.

**Narrative strategy on phones sells, as a niche.**
- Reigns (2016): 600,000 sales in its first month, mostly on mobile, and 2 million by 2019.
- A Dark Room (2013): a short text that grows as you play. It was #1 in the US App
  Store for 18 days without Apple featuring it, and had 2.26 million downloads in under
  two years.

**For Seedborn.** The book at the end is a gap no game fills, and something players
can share, which helps marketing. Seedborn already explains its causes in
`src/evolution/story.gd`, so a book can grow from the world's own reasons. To avoid the
risk above, it would follow Wildermyth: handwritten lines, filled in by the seed and the
choices, with no text generated at run time.

## Sources

- [Civilization VII: emergent narrative](https://civilization.2k.com/civ-vii/archive/dev-diary/emergent-narrative/)
- [Humankind idea: narrative-driven storytelling](https://community.amplitude-studios.com/amplitude-studios/humankind/ideas/3502-dynamic-narrative-integration-for-4x-games)
- [Field of Glory: Kingdoms chronicle](https://www.gamedeveloper.com/press-release/the-chronicle-of-the-kingdom-of-rodrigo-count-of-barcelona-in-field-of-glory-kingdoms)
- [The Fallen Chronicles (ModDB)](https://www.moddb.com/games/the-fallen-chronicles)
- [After Action Report (TV Tropes)](https://TVTropes.org/pmwiki/pmwiki.php/Main/AfterActionReport)
- [Crusader Kings chronicle (PC Gamer)](https://www.pcgamer.com/au/crusader-kings-chronicle-part-7-the-conclusion/6/)
- [Simulation games as narrative machines (Game Informer)](https://gameinformer.com/b/features/archive/2016/11/25/letting-players-tell-the-story-simulation-games-as-narrative-machines)
- [RimWorld and Dwarf Fortress storytelling (Game Developer)](https://gamedeveloper.com/design/rimworld-dwarf-fortress-and-procedurally-generated-story-telling)
- [The trouble with emergent narratives (Game Developer)](https://www.gamedeveloper.com/game-platforms/analysis-story-and-the-trouble-with-emergent-narratives)
- [Wildermyth review (Vice)](https://www.vice.com/en/article/wildermyth-review/)
- [Evolution: The Video Game review](https://gamingcypher.com/evolution-the-video-game-review-for-steam)
- [Reigns passes 600,000 sales (MCV)](https://mcvuk.com/business-news/premium-mobile-title-reigns-passes-600000-sales/)
- [How Reigns sold 1.8m copies (PC Games Insider)](https://www.pcgamesinsider.biz/success-story/66428/how-tinder-meets-game-of-thrones-title-reigns-sold-18m-copies/)
- [A Dark Room sales over two years (Game Developer)](https://gamedeveloper.com/business/a-two-year-look-at-the-sales-of-chart-topping-ios-title-i-a-dark-room-i-)

- [Planetary Life (SourceForge)](https://sourceforge.net/app/planetary-life/)
- [Elysian Eclipse (itch.io)](https://wauzmons.itch.io/elysian-eclipse)
- [Planet Complete (itch.io)](https://sergiomartinez.itch.io/planetcomplete)
- [Thrive: Microbe Stage complete devblog](https://www.revolutionarygamesstudio.com/devblog-50-microbe-stage-complete)
- [Thrive procedural generation wiki](https://wiki.revolutionarygamesstudio.com/wiki/Procedural_Generation)
- [SimEarth (Metacritic)](https://www.metacritic.com/game/simearth-the-living-planet/)
- [Pocket Tactics: best mobile strategy games](https://www.pockettactics.com/best-mobile-strategy-games)
- [The Fermi Paradox (Edge, via PressReader)](https://www.pressreader.com/australia/edge/20210520/286062009404708)
- [Andromeda: Evolving Life (itch.io)](https://f3b5.itch.io/andromeda-evolving-life)
- [Andromeda devlog, Sept 2024](https://f3b5.itch.io/andromeda-evolving-life/devlog/796999/starting-the-journey-fixing-giant-only-evolution-in-my-first-devlog)
- [Hypothetical types of biochemistry (Wikipedia)](https://en.wikipedia.org/wiki/Hypothetical_types_of_biochemistry)
- [Silicon life review (PMC)](https://pmc.ncbi.nlm.nih.gov/articles/PMC7345352)
- [Alternative biochemistries (Harvard CfA)](https://lweb.cfa.harvard.edu/~ejchaisson/cosmic_evolution/docs/text/text_future_5.html)
- [Big Think on alien life](https://bigthink.com/hard-science/aliens/)
- [GalCiv IV Dev Journal #12 forum discussion](https://forums.galciv4.com/518214/reply/3886567)
- [Sword of the Stars technology (StrategyWiki)](https://strategywiki.org/wiki/Sword_of_the_Stars/Technology)
- [Master of Orion tech tree (StrategyWiki)](https://strategywiki.org/wiki/Master_of_Orion/Technology_tree)
- [Stellaris Dev Diary 11: Research](https://forum.paradoxplaza.com/forum/developer-diary/stellaris-dev-diary-11-research-technology.893377/)
- [Star Zeal (ModDB)](https://www.moddb.com/games/star-zeal-4x/images/ship-design-wip/)
- [Civilization: Beyond Earth (PC Gamer)](https://pcgamer.com/civilization-beyond-earth-the-big-things-you-need-to-know)
- [Spore (Earth Magazine)](https://www.earthmagazine.org/article/games-spore-cells-divide-and-conquer)
- [Spore (Scientific American)](https://www.scientificamerican.com/article/the-science-of-spore/)
- [Evolution: The Game of Intelligent Life (Wikipedia)](https://wikipedia.com/wiki/Evolution:_The_Game_of_Intelligent_Life)
