# Rotten Cherries

A Godot 4.7 game, written in GDScript.

## Items and pickups

- An **item** (`items/item.gd`) is one particular thing: its ID and what has
  happened to it, its state, like being rotten. Use it wherever an item is held.
- A **pickup** (`pickups/pickup.gd`) is an item lying in the world. It holds an
  item and adds what only matters there, like position and collision.

The **inventory** (`inventory/inventory.gd`) holds the items being carried, each
one separately so it keeps its own timers. Collecting a harmless item adds it.
Anything with `touch_damage`, like a pinecone, hurts and is gone.
An item that changes state while carried stays in the inventory. The pause menu
lists what's there, using each item's name. That's generated from the state and ID unless
`items.cfg` gives a `name`.

An item can have **actions**, done from the inventory, each using up one item.
An action is its own section in `items.cfg`, like `[CHERRY.eat]`, made of
effects, like `nourish=1`. New actions need no code. A new effect goes in
`Items.EFFECTS` and `_apply_effect()` in `game/game.gd`. Actions are counted in
`stats.items_used` as `ID:STATE.action`.

Every carried item can also be **dropped**, which puts it back in the world as a
pickup worth no points. A dropped pickup is removed when it's gone, where the
others are replaced by a new one. Drops are counted in `stats.items_dropped`,
and picking one up again counts as collecting it.

Not every item has to be a pickup, and things that can't be collected, like
enemies, are neither.

Each kind of item is listed in `items/items.cfg`, which explains each value.
`items/items.gd` reads it, and `main.gd` checks it on startup, showing any
problems instead of the game. Change the check when you add a value.

A change to the same thing, like rotting, is a state on the item. Something made
into something else, like a plank from a stick, is a new item with its own ID.

An item in a state is named `ID:STATE`, like `CHERRY:ROTTEN`, both in
`items.cfg` sections and in stats. A new state goes in `Items.STATES`.

A state's section can give it a timer (`after_seconds`, `vary`).
`items/places.cfg` says how fast each state's timer runs in each place, using the
state's name as the key. Each item rolls its own time once and saves it with its
progress, so it can move between places. Pickups advance timers on the `GROUND`,
and the inventory in `INVENTORY`. Anything else that holds items needs to call
`Item.advance()`.

Exported builds only include `items.cfg` and `places.cfg` because they're in
`include_filter` in `export_presets.cfg`. New export presets and new config files need it too.

## Track every new action

When you add something the player can do, or something that can happen to them
(use, eat, place or craft an item, travel to an area, be hit by an enemy), count
it in the world's stats in the same change. Do this even if nothing shows the
stat yet, because what isn't counted at the time can't be recovered later.

1. Add the stat, with its starting value, to `stats` in `game/game.gd`. Use a
   number for a single total, or a dictionary for a count per item, like
   `items_collected`.
2. Change it where the action happens. Locations and the creature don't touch
   `stats`: they emit a signal, and `game.gd` does the counting.
3. Count items by `Item.get_key()`, so each state is counted separately, like
   `CHERRY:ROTTEN`. For a per-item count, use `_count_item()`.
4. If the action can kill the creature, count it before applying the damage,
   because dying saves the world right away.

For example, eating an item would add `items_eaten = {}` to `stats`, then call
`_count_item(stats.items_eaten, item_id)`.

Saving and loading need no extra code: everything in `stats` is included.

## How worlds are saved

`save_data/save_data.gd` does all the reading and writing. Add new file access
there rather than in game or UI scripts.

| File | Holds |
| --- | --- |
| `user://high_score.cfg` | The best score from any world |
| `user://settings.cfg` | Which world was loaded most recently |
| `user://worlds/<id>/world.cfg` | Name, version, created, last played, whether it's dead, and stats |
| `user://worlds/<id>/state.dat` | How things were when the world was last played |

The folder name is the world's ID. The high score is kept outside the worlds, so
it survives a world being deleted.

### State and stats

- **State** (`state.dat`) is how the world is now: score, health, creature
  position and pickups (saved as `collectibles`). Anything needed to resume goes
  here, including the inventory.
- **Stats** (`world.cfg`) are totals over the life of the world. They only go
  up, so don't use one to hold something that can be spent or removed.

`save_world()` and `load_world()` in `game/game.gd` decide what goes in the
state. To save something new, add it to both. The creature's position is the
exception: it's loaded in `_enter_tree()`, so it's in place before physics runs.

### When it saves

Every 30 seconds, when pausing, when leaving the world, when the window closes,
on Android's back button, when the app goes to the background, when the creature
dies, and right after a new world is first loaded.

A frozen world (the one shown behind the start screen) never saves.

When the creature dies, the world is marked dead. Its files are kept, but it
can't be played again.

### Keeping old saves working

- A save can be missing anything added after it was made, so give every value a
  default when loading it.
- Renaming a stat or a state key loses what was saved under the old name.
- Items are saved and counted by their ID, the `[SECTION]` name in `items.cfg`.
  Never change or reuse an ID. Names shown to the player can change. A saved ID
  that no item has loads as a cherry. State names are saved too: don't rename
  them. A state the item doesn't have loads as the normal item. The state is
  checked after the ID, so an unknown rotten item loads as a rotten cherry,
  on purpose.
- A new item needs a new ID. Anything else that saves items, like an inventory,
  should save their IDs too.
- Pickups are saved as a list and restored in node order.
- `WORLD_VERSION` is written when a world is created, but nothing reads it yet.
  If a change makes old saves unreadable, raise it and handle the old version
  when loading.

### Writing safely

Files are written under a `.tmp` name and then renamed over the old one, so an
interrupted save leaves the last good one in place. Use `_save_config()` for
config files. `world.cfg` holds several things written at different times, so
load it before changing it.

## Planned: event sections

Not built yet. Revisit when working on the environment changes.

An item's `touch_damage` happens on touch. The idea is for events like that to be
sections like actions, using the same effects. The `on_` prefix means it happens by
itself, and a section without it is a button.

```ini
[PINECONE.on_touch]
damage=1

; Hitting a stone with a fireball breaks off pebbles.
[STONE.on_hit]
gives="PEBBLE"
```

Still to work out:

- Something to stop pebbles being spammed, like a timeout or health for the stone.
- Whether an item is kept when collected. Today that's "it has no `touch_damage`".
