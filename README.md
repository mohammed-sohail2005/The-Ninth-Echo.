# The Ninth Echo

A first-person puzzle game about a house that remembers. You carry the **Law Lens**, which can take a physical law from one thing and give it to another. Every room also has an **Echo**, a second version of the same space where loose things rise instead of fall.

This is an early build with three rooms out of a planned 12 to 15, made with [Godot 4.8](https://godotengine.org) and GDScript.

## Play

1. Download **Godot Engine 4.8 for Windows** (the standard version) from the [Godot archive](https://godotengine.org/download/archive/4.8-stable/) and unzip it into `tools/godot/`.
2. Double-click **Play The Ninth Echo.bat**.

To edit the game, open `project.godot` in Godot. The rooms are ordinary scenes in `scenes/rooms/`.

## Controls

| Action | Key |
|---|---|
| Move, look | W A S D, mouse |
| Run, jump | Shift, Space |
| Take a law | Left click |
| Give a law | Right click |
| Pick up or put down | E |
| Swap between the Room and its Echo | Q |
| Hint (three levels) | H |
| Reset the puzzle | R |
| Pause | Esc |

Every key can be changed under Options, Controls.

## The rules

1. Taking a law **moves** it. It is never copied and never lost.
2. The Lens holds one law, and so does each object. If both are full, they trade.
3. A law stays on its object in both the Room and the Echo.
4. The Lens empties when you leave a room.

| Law | Symbol | What it does |
|---|---|---|
| Lightness | Two chevrons | Weightless in both worlds. You can carry it, but it will not hold you up. |
| Stillness | A pause sign in a circle | Fixed in place in both worlds. You can stand on it. |

## Project layout

| Folder | Contents |
|---|---|
| `scenes/` | The main scene and one scene per room |
| `scripts/` | Player, game flow and room logic |
| `scripts/parts/` | Building blocks for rooms: law objects, plates, doors, veils, fragments |
| `scripts/autoload/` | Settings, saving, sound and the Echo |
| `assets/` | Icons and shaders. All sound is generated in code. |
| `tests/` | An automated player that solves, breaks and tries to skip every room |
| `docs/DESIGN.md` | Design rules, story notes and what comes next |

## Tests

```bash
bash tests/run.sh
```

The automated player sends real key and mouse events. It solves all three rooms, collects every fragment, checks the rules and menus, and tries to skip puzzles.
