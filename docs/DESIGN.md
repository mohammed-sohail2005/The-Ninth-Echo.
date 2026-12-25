# Design notes

## Status

| Milestone | State |
|---|---|
| 1. Grey box: movement, Lens, Echo, saving, test rooms | Built |
| 2. First three rooms with final art, audio, hints and menus | Hints, menus and placeholder art and sound are in. Final art, music and voice are not. |
| 3. Playtest with at least five new players | Not started |
| 4. More dimensions | Not started |

Do not build more rooms until new players can finish these three without help and want to know what happens next.

## Scope

The plan is 12 to 15 rooms and about four laws, not 30 levels. All nine dimensions stay as places in the story, but they do not each need a new mechanic.

## Rules that every room must keep

- The four Lens rules in the README never change from room to room.
- Loose things rise in the Echo. The player does not.
- Only heavy or still things are firm enough to jump from. Weightless things, and loose things in the Echo, give way.
- Swapping needs solid ground, and is refused if a wall stands there in the other world.
- Anything that falls out of the room comes back to where it started, so no puzzle can become unsolvable.
- Each law has its own colour, symbol, surface pattern and sound. Never rely on colour alone.
- Amber veils are solid in the Room. Violet veils are solid in the Echo.

## Rooms

| Room | Teaches | Intended solution |
|---|---|---|
| The Hallway | Taking, giving and carrying | Make the block light, carry it to the plate, take the Lightness back |
| The Stopped Clock | The Echo and Stillness | Let the slab rise in the Echo, freeze it between the marks, swap back and climb |
| The Missing Floor | Both laws together | Make the slab light, fetch Stillness through the veil in the Echo, hang the slab over the gap, then repeat the plate trick on the far side |

Each room hides one fragment.

## Story (draft, needs a decision)

The rooms need one secret to point at. This draft is what the current clues use, and it can still be changed cheaply:

- **The choice:** one night the telephone rang nine times. The player stood beside it and let it ring. The ninth call left a message, and they have never played it.
- **The house:** each of the eight dimensions locks away one ring. The ninth holds the message.
- **The voice:** the calm recorded voice is the player's own. "I would leave it, if I were you" is meant literally.

Clues already placed: nine picture frames with the ninth empty, a telephone off its hook, a clock stopped at 9:09, nine scratches on a wall, a wiped answering machine.

Still open: who was calling, and why the player did not answer. The three endings depend on it.

## Making a new room

1. Duplicate a scene in `scenes/rooms/` and add it to `ROOMS` in `scripts/main.gd`.
2. Keep a `Marker3D` named `Spawn` and an `Area3D` named `Exit`.
3. Build with the nodes in `scripts/parts/`. They update live in the editor when you change their size.
4. Add a `solve_` scenario and an attempt to cheat to `tests/playthrough.gd`.
