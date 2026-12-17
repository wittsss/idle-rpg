# Hearthmoor — an idle chronicle (preview)

An original fantasy idle RPG built in **Godot 4.8**. Your hero trains skills and
fights while you're away, in chunky, hand-painted-style 3D scenes.

![Combat](docs/screenshots/combat.png)

## What's in this preview

| Activity | Zone | What happens |
| --- | --- | --- |
| Woodcutting | Elderwood Grove | Chop an ancient elderwood in a golden forest clearing |
| Mining | Cinderdeep Mine | Break glowing emberstone at a quarry at dusk |
| Fishing | Mirrorlake Shore | Fish from a dock on a mountain lake |
| Combat | 4 zones: Hollowfang Crypt, Thornwild Hollow, Emberfall Caldera, Frostveil Peaks | Hold a rune circle against waves of each zone's creatures with fireballs, Frost Nova and Starcaller's Wrath. Every 5th wave brings a mini boss whose trophy unlocks the next zone |

- **World event:** a *Starfall Surge* every 5 minutes (first one 45s in): 60 seconds of double XP, double loot and falling stars that also hit enemies.
- **Offline progress:** close the game and your hero keeps working, up to 8 hours.
- **Bags and gold:** sell everything you gather.
- **Gear sets:** each combat zone drops its own 8-piece set (Gravewarden, Thornweave, Cinderforged, Rimebound) with rolled stats and rarity. Wear 2 or 4 pieces of a set for bonuses that change how combat plays. Equipped gear recolours your hero.
- **Hero sheet:** rename your hero, see stats, set bonuses, equipment and the gear bag (press *Hero* in the top bar).
- Saves automatically every 10 seconds and on exit. Press F11 for fullscreen.

| | |
| --- | --- |
| ![Woodcutting](docs/screenshots/woodcutting.png) | ![Mining](docs/screenshots/mining.png) |
| ![Fishing](docs/screenshots/fishing.png) | ![Combat](docs/screenshots/combat.png) |

| | |
| --- | --- |
| ![Thornwild Hollow](docs/screenshots/combat_thornwild.png) | ![Emberfall Caldera](docs/screenshots/combat_caldera.png) |
| ![Frostveil Peaks](docs/screenshots/combat_frostveil.png) | |

See [GAME_DESIGN.md](GAME_DESIGN.md) for the roadmap.

![Hero sheet with gear](docs/screenshots/gear.png)

## Project layout

- `scripts/game.gd`: global state (autoload `Game`): skills, XP curve, bags, events, save and offline progress
- `scripts/main.gd`: camera, sun and zone switching
- `scripts/ui.gd`: the whole interface, built in code
- `scripts/hero_sheet.gd`: hero sheet with 3D portrait and equipment slots
- `scripts/hero.gd`, `scripts/enemy.gd`: characters with procedural animation
- `scripts/zones/*.gd`: one file per activity zone
- `scripts/art.gd`, `scripts/fx.gd`: shared materials, props and spell effects
- `shaders/water.gdshader`: lake water

All art is generated in code from simple shapes; there are no external assets.

## Play in the browser

Every push to `main` builds the game and deploys it to GitHub Pages: https://wittsss.github.io/idle-rpg/  
The Windows build is on the same site: https://wittsss.github.io/idle-rpg/Hearthmoor-windows.zip

## Building

```sh
godot --headless --export-release "Windows Desktop" build/windows/Hearthmoor.exe
godot --headless --export-release "Web" build/web/index.html
```

Screenshots of every zone, rendered headlessly: `tools/shots.sh OUT_DIR [woodcutting mining fishing combat event]`
