# HeartSlayer

A fantasy dating sim built in Lua for the TIC-80 fantasy console. You play Anka, a broke adventurer who arrives in the town of Lavos looking for work, and every job on the town's board leads to a monster: a dragon, a fairy, a lich, or a siren. Talk your way into their hearts, or die trying.

**[Play it in your browser](https://moon-lilies.github.io/heart-slayer/)** (arrow keys to move, Z and X for the A and B buttons)

![Title screen](screenshot-title.png)

Final project for a games systems course (CS 86), built with a partner. Character art by Maude Roseberry Verreault.

## About the game

HeartSlayer draws on romance games like *Stardew Valley* and *Date Everything!* and on choice-driven story games like *Slay the Princess*, *The Stanley Parable*, and *Doki Doki Literature Club!*. Each love interest is based on a mythological creature and has her own route:

- **Scylla the Dragon**, found in the mountains after Anka picks up a scale in the burned farmlands.
- **Kayasa the Fairy**, met while foraging for wisteria in the enchanted glades.
- **Renna the Lich**, hiding in the abandoned library.
- **Andromeda (Meda) the Siren**, whose song draws Anka into a sea cave.

In all there are 38 choices, around 30 deaths, and 12 endings, from friendship to romance to quietly giving up on adventuring.

## How it plays

1. **Arrive.** An opening cutscene walks Anka through the forest, past the town guard, and into the tavern, with short stretches where you explore on your own.
2. **Pick a job.** The job board is a map with four postings. Each posting leads to a short scene, and you can back out and try another before committing.
3. **Commit to a route.** The game asks you to confirm before you follow a lead, because there is no turning back.
4. **Choose your words.** Each route is a chain of choices. The wrong answer is usually fatal, and a death sends you back to the choice that caused it rather than to the start.
5. **Reach an ending.** After an ending, you can return to the job board to try another route.

## Design choices

- **Deaths as checkpoints.** The routes are built around wrong answers that kill you, in the spirit of *Slay the Princess*. Retrying from the fatal choice keeps that from being frustrating and turns each death into part of the story.
- **Words over pictures.** A narrator describes what TIC-80's small sprites and 16 colors can't show, so the writing carries the drama and the art carries the characters.
- **A different feel for each route.** Every route has its own palette and scenes, most have their own death cards, and some add their own mechanics, like timing a current and avoiding a shark in Meda's dark sea cave.

The full design write-up is in [`writeup/README.md`](writeup/README.md).

## Technical highlights

- **Story as data (Command).** The whole story is one list of small command objects such as `Say`, `Choice`, `MCWalk`, and `Bg`. A runner executes them in order, branching uses labels and flags, and most commands return an undo closure, which lets the player step back through dialogue as far as the last checkpoint.
- **Screen stack (State).** Title, play, exploration, choice menu, job board, and end menu are states on a stack. Only the top state updates, but every state draws, so a menu appears over a paused scene and the scene resumes exactly where it was.
- **Fitting four routes into one cartridge (Flyweight and lazy loading).** The routes need about 390 tiles of art, more than TIC-80's 256 sprite slots. Each route's art is packed into unused map memory and copied into shared sprite slots only when the player commits to that route. Expressions are stored as small tile patches over one base portrait rather than as whole copies.
- **Per-scene palettes.** Nine colors are shared by every scene and seven are swapped in per scene or route, so each location gets its own look within the 16-color limit.
- **Scenes drawn in code.** Tile-hungry scenes like the dragon's true form, the moonlit grotto, the lich's ritual chamber, and the hill under the stars are drawn with TIC-80's drawing functions instead of tiles.

## Tech stack

Lua, TIC-80

## Running it

The easiest way is the browser link above. To run it locally in TIC-80:

```bash
cd game
tic80 --fs .
```

Then, at the TIC-80 prompt, type `load game.lua` and `run`.

**Controls:** arrow keys to move and pick choices, Z (the A button) to advance and confirm, and X (the B button) to step back through dialogue.

To rebuild the web version after changing the game, run `load game.lua` and `export html heartslayer.zip` in TIC-80, unzip the result, and copy `index.html`, `cart.tic`, `tic80.js`, and `tic80.wasm` into `docs/`.

## Project structure

| Path | Contents |
| --- | --- |
| `game/game.lua` | Full game source, including the art, map, and palette data |
| `docs/` | Browser build served on GitHub Pages |
| `writeup/README.md` | Design write-up |
| `writeup/images/` | Images used in the write-up |

## My role

My partner Isabelle Garrard and I came up with the concept and the base character designs together, and she set up the framework for dialogue and scenes. I coded the game and made the visuals beyond the character art, building backgrounds, scenes, and effects from tiles and code. Maude Roseberry Verreault drew the character portraits and sprites.

## Credits

- **Developers:** Isabelle Garrard and Persephone Moon
- **Character art:** Maude Roseberry Verreault
- **Inspirations:** *Stardew Valley*, *Date Everything!*, *Slay the Princess*, *The Stanley Parable*, and *Doki Doki Literature Club!*
