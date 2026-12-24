# BROKEN CYCLE

*A 2D turn-based JRPG inspired by the classic Final Fantasy games and The Legend of Dragoon.*

> **Status:** early development. The story and the core design are planned and the foundations are in place: a test map to walk on, someone to talk to, random encounters and a playable test battle that gives experience, levels and Scales (with Defend, elemental weaknesses, combo points, techniques and a first secret combo), a shared bag with potions, a pause menu (items, equipment, skill tree, squad, status, save), a title screen to start or load a game and touch controls for phones and tablets, with Time Fantasy pixel art for maps and heroes (enemies are still placeholders).

---

## The world

Every few centuries the great dragons grow old. When they do, sanctuaries appear across the land, each one the nest of a dragon, and a handful of people **awaken** as its chosen. They set out to find one another, pass the trials of their sanctuaries, and finally give their power back so that magic can be reborn for everyone. This is the **Cycle**, and the world has always lived by it.

Except the last Cycle failed.

The legend says that one of the chosen betrayed the others at the very end, and vanished. Nobody speaks his name anymore. Since that day magic has been slowly rotting, and the rot has a name: **Blackfrost**, a black cold that spreads through the land and twists the creatures it touches.

Now the sanctuaries have appeared again. A new Cycle has begun, and with it the hope of finally breaking the curse.

In a cave near a small village, a man wakes from a very long sleep. He has no memories, no mark of the chosen, and no name. Just a strange power that answers when he needs it.

## Gameplay

- **Pure turn-based combat.** Strategy first: no timing or reflex mechanics. A visible turn timeline shows who acts next.
- **Guard and Breach.** Breaking an enemy's guard opens a **BREACH**: the enemy loses its next turn and is open to heavy punishment.
- **Defend.** Spend a turn to halve the damage you take until your next turn and recover a little health.
- **A signature technique for everyone.** Each hero starts with a technique of their own, outside the skill tree: a guard-piercing spark, a quick double blow, a stone shield that covers the whole party.
- **Combos.** Basic attacks build combo points, techniques spend them, and some techniques chained in the right order on consecutive turns end in a secret finisher, recorded in a Combo Book.
- **Transformation.** Each chosen can unlock a dragon-born form that lasts a few turns. Its bar fills by breaking guards, punishing staggered enemies and playing to each character's personal trait, and it carries over from one battle to the next. Transforming doesn't cost the turn; the form grows through personal trials in each sanctuary, and the fragments offered to one's dragon make it last longer.
- **Corruption.** Power has a price: the more Blackfrost a character absorbs, the stronger and more fragile they become.
- **Six elements, eight reactions.** Water, Fire, Ice, Lightning, Wind and Earth, in two triangles of strengths. An enemy's element is always shown; its weaknesses are found by hitting it, and remembered. Marks left on enemies combine into reactions such as Steam, Shatter or Magma.
- **A party that matters.** 3 fighters out of 7 companions. Swapping someone in from the bench uses your turn, but the newcomer acts right away. Healing, defending and swapping fill a shared squad bar that unleashes a full-party attack. Bonds grow by fighting side by side, with duo techniques.
- **Growth.** Up to level 70, with a skill tree of four branches shared by every character (Combo, Magic, Support, Soul) and colored by each one, and nodes that can be reset at will.
- **Bag and Scales.** One shared bag, equipment from common to legendary where rarity is about special effects, and dragon-scale coins called Scales.
- **Exploration.** Random encounters, a world that starts linear and opens up, and nothing lost forever.

## Look and feel

16-bit pixel art, side-view battles (party on the right, enemies on the left), layered parallax backgrounds, 2D lights and particle effects. The map breaks into pixels on the way into a fight. A medieval world of its own: light on the surface, with a story that takes its time and doesn't always tell you who is right.

## Demo: *Chapter I – The Nameless*

The first goal is a complete, playable first chapter (about 1–2 hours): a narrated prologue, the awakening in the cave, the festival in the village, the first battles, the road beyond, and the first sanctuary.

## Built with

- [Godot 4](https://godotengine.org/) and GDScript
- Made for PC, also meant to be played in a phone or tablet browser: controls always go through Godot input actions (keyboard, controller, touch)
- Game logic kept fully separate from graphics, so that the battle system and the rules can be tested without any visuals and the art can be upgraded later without touching the logic
- Game data (characters, enemies, skills, items) stored in data files, not in code, and every general balance rule (battle numbers, experience curve, bag and shop rules, equipment rarity) in a single file (`data/balance/game_balance.tres`) that can be tuned from the editor
- [GUT](https://github.com/bitwes/Gut) for automated tests

## Getting started

1. Download [Godot 4.7](https://godotengine.org/download) (standard version, not .NET). No installation needed: it is a single program.
2. Put the licensed art in `assets/time_fantasy/` (not included in the repository, see `assets/time_fantasy/README.md`). Without it the game still runs with magenta placeholders.
3. Open Godot, choose **Import**, and select the `project.godot` file in this repository.
4. Press **Play** (F5): the title screen opens. Choose **New game** to start Chapter I: a narrated prologue (Enter, Space, A or a tap goes on; Skip, Esc or B skips it), then the cave of the opening (arrow keys, WASD or a controller; Enter, Space or A to examine what glints), or **Load game** to continue from a save. On the map, **Tab**, **Esc** or **Start** opens the pause menu: use potions, change equipment, spend skill points, choose who fights, check the stats and save in one of three slots (Esc, Backspace, X or B goes back). After some steps a random encounter starts a battle; in battle every hero can attack, use **Techniques**, **Defend** or use an item (Lin's Double Strike spends combo points, Bram's Stone Shield protects the whole party) (the test battle run by itself with F6 teaches her the whole tree: try Double Strike, then Attack, then Air Slash; tick **Test Full Bars** on the battle scene to start with Lin ready to **Transform** and the squad attack ready); win it to see the experience and Scales gained and **Continue** to get back to the same spot. The cave's way out leads across a small meadow at sunset (no fights there) to the village of Brenna, on the night of its feast: talk to the villagers, find the two brothers everyone is celebrating, then head to the square (the first battles of the game teach the basics as they happen). After the night in the brothers' house, the road east leads into Brenna Woods and then Hollen Hills, the open area with random encounters (corrupted wild animals, and now and then something rarer), with a chest in each map, a signpost and a spring that heals the party. Past the hills lies the town of Hollen, with a monument in its square, townsfolk to talk to, a store (potions and repellents: use a repellent from the pause menu to keep wild beasts away for a while) and a smithy (the first equipment; it also buys what you don't need), and an inn where the party sleeps for a few Scales and wakes up with full HP. East of the town the road goes underground into the Whispering Tunnel, a dark passage where a breath of wind always blows; walls of black frost block the way (examine them), and creatures born from the Blackfrost attack in random encounters. Two chests and a healing spring wait along the way, and in the great hall at the end something is lying in wait for the party. Once it is beaten, the way north climbs out onto the ridge, to the Nest of Winds: only the chosen one may go past the standing stones, so Lin walks on alone while the others wait, and at the nest a voice in the wind puts him to the test: a battle fought alone. Pass it and Lin offers the fragment won from the tunnel's boss, unlocking his first dragon form, before going back to the others. On the way down from the shrine someone is waiting for him: the last battle of the chapter, which leads to the end screen and back to the title (the automatic save remembers it). The old test field is still in the project for trying things out (open `test_field.tscn` and press F6): there, walk next to the traveler and press Enter, Space or A to talk; walk a few steps up from the start and another test cutscene plays; walk left for an ambush (a cutscene with a battle in the middle); the blue pool on the right heals the party; follow the road to its east end to walk into a second test map (a small clearing), where the traveler explains how to come back, by foot or through a scene that carries you to the spring. Lose a battle to see the Game Over screen. On a phone or tablet a joystick appears under your left thumb and two buttons on the right open the menu and talk; in battle, tap a command and then the enemy (to try this on a PC, turn on **Broken Cycle > Debug > Touch Controls On PC** in the Project Settings with Advanced Settings shown). The heroes and maps use the Time Fantasy art; enemies in battle, portraits, the chests, the prologue's pictures, the cave's centrepiece and the black frost are still placeholders.
5. To run the tests, open the **GUT** panel at the bottom of the editor and press **Run All**.

## Project structure

| Folder | What lives there |
|---|---|
| `core/` | Pure game logic (battle, stats, progression). No graphics, testable on its own. |
| `data/` | Game data as Godot Resources: characters, enemies, skills, items. |
| `presentation/` | Scenes, UI, animations and effects. Listens to the logic through signals. |
| `assets/` | Art and audio, looked up by logical id through the asset registry. |
| `tests/` | Automated tests of the logic. |
| `addons/gut/` | The GUT test framework (third-party). |

## Roadmap

- [x] Story and core design
- [x] Project skeleton and test setup
- [x] Asset registry
- [x] Data format (characters, enemies, skills, localization)
- [x] Battle logic, testable without graphics (turn timeline, damage, guard and Stagger, scripted defeats)
- [x] First playable battle screen (placeholder graphics)
- [x] Battle presentation with pixel art: a layered backdrop for every place, animated monsters, turn order with faces, command and party panels
- [x] Game state and save system (party, story flags, JSON saves)
- [x] Exploration: free movement on tile maps, random encounters by distance walked
- [x] Dialogue: text box with name and portrait (the four main characters have their own face), dialogues as data, story flags
- [x] Cutscenes: steps as data (walk, wait, talk, set a flag), play-once scenes
- [ ] Chapter I, built first as a rough playable skeleton (complete, from the prologue to the end screen), then polished:
  - [x] The opening cave
  - [x] The meadow between the cave and the village
  - [x] The village of Brenna: the feast, the first battles with tutorial tips, the night in the brothers' house
  - [x] The open area beyond the village: Brenna Woods and Hollen Hills, with corrupted wild animals and rarer creatures in random encounters, two chests, a signpost and a healing spring
  - [x] The town of Hollen: the map, the monument in the square and its scene, the store and the smithy with the shop window, the inn (done)
  - [x] The Whispering Tunnel (dungeon): the maps, the walls of black frost, the creatures, the chests, the spring and the boss
  - [x] Lin's shrine, the Nest of Winds: the map, the arrival where Lin goes on alone, the trial against his echo, the first transformation and the way back
  - [x] The final battle at the shrine and the end of the chapter
  - [x] The narrated prologue, with stand-in illustrations
  - [ ] Polish: dialogue, art, shop interiors, balance
- [x] Links between maps: exits you walk into, named arrival spots, scenes that end on another map, a fade around every trip, the autosave on arrival
- [x] Richer cutscenes: camera moves, fades, characters turning, appearing and leaving, companions joining, gifts, steps that depend on story flags, scenes that start when a map opens
- [x] Battles in the story: battles started by cutscenes, HP that carry over, Game Over (random encounters: back to the last save; story battles and bosses: Retry too), autosave when entering a new place
- [x] Pixel art: Time Fantasy tiles (with Godot terrains for painting paths), walking characters, animated side-view battlers
- [x] Growth: experience and levels (up to 70), stats that grow per character, skill trees with four branches (no menu yet)
- [x] Inventory, Scales (money) and equipment: one shared bag (up to 99 of each item), potions usable in battle, equipment with rarities, boss rewards, shop and barter logic (a shop window to buy and sell; no barter window yet)
- [x] Pause menu (items, equipment, skill tree, squad, status) with 3 manual save slots plus the autosave, and a title screen with New game and Load
- [x] Touch controls: floating joystick and Interact/Menu buttons on maps, tap commands and targets in battle
- [x] Battle mechanics, part 1: Defend, elemental weaknesses and resistances (remembered once found), combo points, techniques, secret combos and the Combo Book, one balance file for every battle number
- [x] Battle mechanics, part 2: transformation (Lin's Wind Form), squad bar and squad attack, swapping fighters in battle; every general balance rule in one file
- [ ] *Chapter I – The Nameless* playable demo

---

*Art: [Time Fantasy](https://finalbossblues.itch.io) by finalbossblues. The art is licensed and not included in this repository: see `assets/time_fantasy/README.md`.*

*Broken Cycle is a personal project and a first game, built step by step while learning.*
