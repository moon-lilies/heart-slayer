# HeartSlayer: Make Project Write-up

## Background

We began by drafting the romanceable characters and their story paths, drawing on romance games like *Stardew Valley* and *Date Everything!* and story games like *Slay the Princess*, *The Stanley Parable* and *Doki Doki Literature Club!*. As in those games, the player's choices decide which ending they reach.

The player is Anka, an adventurer who has just arrived in the town of Lavos looking for work. There are four love interests, each based on a mythological creature:

- **Scylla the Dragon**, hunted in the mountains after Anka finds a scale in the burned fields.
- **Kayasa the Fairy**, met while foraging for wisteria in the enchanted woods.
- **Renna the Lich**, hiding in the abandoned library.
- **Andromeda (Meda) the Siren**, whose song draws Anka into a sea cave.

After an opening cutscene, the player picks quests from a job board map; some locations unlock only after others (the mountains open after the farmlands). The game asks the player to confirm before committing to a route. Each route has branching choices, deaths that return the player to a checkpoint, and several endings, after which the player can return to the job board. A narrator describes what TIC-80's limited graphics can't show.

## Graphical choices

We wrote the game in Lua for TIC-80, whose multicolored sprites and swappable 16-color palette suited a character-driven game.

Character art is by Maude Roseberry Verreault, a friend of Percie's.

<img width="240" height="240" alt="Scylla the dragon" src="images/scylla.png" />

Scylla the dragon

<img width="240" height="240" alt="Renna the lich" src="images/renna.png" />

Renna the lich

<img width="240" height="240" alt="Kayasa the fairy" src="images/kayasa.png" />

Kayasa the fairy

<img width="240" height="240" alt="Andromeda (Meda) the siren" src="images/meda.png" />

Andromeda (Meda) the siren

<img width="240" height="240" alt="Anka, the adventurer" src="images/anka.png" />

Anka, the adventurer

## Design patterns

### Command

The whole story is a list of small command objects: `Say`, `Narrate`, `Choice`, `MCWalk`, `Bg`, `Card` and so on. A runner executes them in order, waiting on blocking ones like dialogue or a walk. Branching uses `Label`, `Goto`, `Choice` and flag commands, so a route is data rather than nested conditionals. This kept the dialogue readable and let us reorder scenes without touching the engine. Most commands can also return an undo, which made rewinding to checkpoints easy.

### State

The game has six screens: Title, Play, Explore, ChoiceMenu, MapBoard and EndMenu. Each is an object with `update` and `draw` methods and optional `enter` and `exit` hooks. Instead of switching screens with a long chain of conditionals, we keep them on a stack, which makes the game a pushdown automaton.

Only the top screen updates, but every screen draws from bottom to top, so a choice menu appears over the scene and the scene resumes exactly where it was when the menu pops. This works because the story's state lives in the script context (`ctx`), not in any screen; a flat state machine would have needed the scene saved and restored by hand.

### Flyweight

TIC-80's small memory made Flyweight especially useful:

- **Maps:** the tilemap is a grid of single bytes pointing at shared 8×8 tiles. Whether a tile is solid belongs to the tile type (a `SOLID` table), not to each cell. Most locations are regions of one large map. Each scene is a table entry with a camera position, palette and draw function; tile-hungry scenes like the dragon's lair and Meda's grotto are drawn in code.
- **Palettes:** nine colors are shared by every scene, and seven are swapped per scene or route.
- **Expressions:** each portrait is a 64-tile base face, and each expression is about five tiles that differ (tears, a frown). Our build script cuts out those patches, and the game draws them over the base at runtime. We use this for Anka and all four love interests.
- **NPCs:** each NPC instance holds only its own state (position, facing, animation timer) plus a reference to a shared character record. Townspeople share sprites, and left-facing views are flipped right-facing ones.

### Lazy Initialization

Even with Flyweight, the four routes' portraits and overworld sprites add up to about 390 tiles, more than TIC-80's 256 sprite slots. Each route's art is therefore packed into unused rows of map memory (`ROUTEPACK`), with a table of the sprite slots it belongs in. Nothing is copied at start, and all four love interests share placeholder slots. When the player commits to a route, `LoadRoute` copies that route's tiles into sprite memory with `memcpy` and attaches the character's expression set. After an ending, `reset()` restores the original art, and persistent memory (`pmem`) sends Route Select back to the job board.

### Singleton

`Game` is a single global table for anything that must persist between scenes: the chosen route and the story flags. Revisiting a location, for example, skips its introduction, and visited locations get a checkmark on the map. Lua has no access control, so the single instance is a convention. Most changes go through commands such as `SetFlag` and `SetRoute`, which keeps them in one place and easy to rewind at a checkpoint.

### Update Method

Anything that moves on its own updates once per frame: Anka, NPCs, and effects such as fireflies, embers and the shark's fin. Characters and props share one draw list sorted by the y-position of their feet, so Anka walks correctly in front of and behind them. Because only the top state updates, Play and Explore each update the sprites themselves.

## What we would add or improve

- **Color:** each love interest gets only seven colors of their own, so converting the original art lost some detail.
- **Sprite size and count:** walking sprites are 16×24 pixels, so detailed designs had to be shrunk and fixed pixel by pixel. Most townspeople face only one or two directions.
- **Animation:** walk cycles and idle loops would need three to four frames per direction per character, several times our sprite budget. Characters glide or bob instead, and expressions change instantly.
- **Sound:** the game has no music or sound effects.

## Conclusion

HeartSlayer let us use the patterns from class on real problems. Command turned a branching story into data, the State stack let menus sit over a paused scene, and Flyweight and lazy initialization fit four characters' worth of art into a machine with room for a fraction of it. Most of our limits came from TIC-80's memory and palette, and most of our solutions came from sharing data instead of duplicating it.
