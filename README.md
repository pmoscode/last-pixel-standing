# Last Pixel Standing

[![pipeline status](https://gitlab.com/pmoscode/last-pixel-standing/badges/0.1.0/pipeline.svg)](https://gitlab.com/pmoscode/last-pixel-standing/-/commits/0.0.12)

![The Ember Forge](docs/screenshot-forge.png)

The kingdom of Rasteria has gone dark. One last pixel is left, and Pix carries it down to the Source
to kindle all colours again. Its bearer must never strike a blow, so lure your enemies into the traps
and let the dungeon do the fighting.

- 3 tutorial maps and 18 levels in three chapters: The Dungeon, The Drowned Crypt, The Ember Forge
- Every chapter has its own enemies and the weapon against them (third item slot):
  - **The Dungeon:** slimes split when struck, salt or fire settles them. Mimics pretend to be chests.
  - **The Drowned Crypt:** wraiths pass through walls and fear only light: flares, or lamps that Pix lights by running past.
  - **The Ember Forge:** golems ignore fire and spikes, water stops them. Imps blow up themselves and everybody around.
- Keyboard and gamepad
- Four difficulties that play differently (`RULES` in `Global.gd`):
  - **Easy:** two hunters at a time, a hit only costs a heart, no game over, every defeat makes the map easier
  - **Normal:** up to four hunters at a time, one hit loses the battle, three tries per map
  - **Hard:** everybody hunts, faster enemies, two lifes for the whole journey, no extra ammo
  - **Nightmare:** like Hard, even faster, one life

## Development

Made with Godot 4.8 (Forward+).

- **Level design:** paint the old 16px tiles on `TileMap` / `TileMap_overlay` of a map inheriting from
  `Maps/BaseMap.tscn`. `Maps/MapSkin.gd` turns them into walls, floor, light and shadows of the chosen `biome` at runtime.
- **Biome tiles:** `tools/bake_tiles.py` (needs numpy and Pillow) draws the images in `Ressources/Biomes`.
- **Player:** `tools/bake_player.py` (needs Pillow) draws Pix (`Characters/Player/pix.png`) to match the story pictures.
- **New enemies:** inherit from `Characters/Enemies/GenericEnemy.tscn` and set `immune_to`, `weak_to` and `ammo`.
  Traps and items carry a `kind` of damage (fire, blast, spike, pit, salt, light, water).

### Tasks

`Taskfile.yml` wraps the common commands for [Task](https://taskfile.dev): `task` lists them all,
`task run` starts the game, `task test` runs all tests, `task build` exports for Linux, Windows and macOS.

### Tests

```bash
# a bot plays the given maps from start to exit
godot --headless --fixed-fps 60 res://tests/playthrough.tscn -- 4 5 6
# the same on Easy (difficulty 0 to 5)
godot --headless --fixed-fps 60 res://tests/playthrough.tscn -- d0 4 5 6
# game flow
godot --headless res://tests/flow.tscn -- death chapter ending ammo pause easy refill slime mimic wraith golem imp
# screenshots
godot res://tests/screenshots.tscn -- /tmp menu storyintro 4 21
```

## Credits

### Tiles, traps and monsters

- <https://pixel-poem.itch.io/dungeon-assetpuck>
- <https://oddpotatogift.itch.io/16x16-dungeon-tileset>
- <https://arktentrion.itch.io/pixel-rpg-asset-pack>

Story pictures, enemies and props were generated with Z-Image Turbo in ComfyUI.

### Player

- <https://biloumaster.itch.io/free-rpg-asset>

### Music

All tracks are CC0:

- [Cave Theme](https://opengameart.org/content/cave-theme) by Brandon75689
- [Dark Shrine Loop](https://opengameart.org/content/dark-shrine-loop) by qubodup, yd
- [Forgoten tomb ambience](https://opengameart.org/content/forgoten-tomb-ambience) by kindland
- [Determined Pursuit](https://opengameart.org/content/determined-pursuit-epic-orchestra-loop) by Emma_MA
- [Ending Scene](https://opengameart.org/content/ending-scene) by nene
