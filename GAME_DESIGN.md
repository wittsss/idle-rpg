# Hearthmoor — Game Design

The reference for what we're building and in what order. Keep later work
consistent with this file, and update it when a decision changes.

## Pillars

- **Original world.** Our own names, zones, creatures and art. Inspired by
  classic chunky, hand-painted fantasy MMOs, never copied from one.
- **Idle first.** Everything progresses while the player is away; being online
  is rewarded with spectacle and small bonuses, never required.
- **Readable and flashy.** Saturated colours, big silhouettes, loud spell effects.
- **Desktop app.** Godot 4, shipped as a Windows executable.

## Art direction (preview 5)

Classic-MMO feel: heroic human proportions, oversized pauldrons, tabards and
boots; textures with the lighting painted in (dark cavities, bright edges,
lit tops); saturated colours; leafy card-canopy trees; textured ground with
dappled shadows. Designs, names and emblems are our own.

- Hero: Blender script `tools/blender/build_hero.py` builds the mesh and bakes
  painted textures in Cycles. Unarmoured he wears a tunic, leather and a cape;
  equipping a slot adds that armour piece, tinted with the set's colours.
- Textures: `tools/gen_textures.py` paints tileable textures (paint, ground,
  rock, bark, planks, flagstone, foliage, leaves). `Art.mat(colour, ..., kind)`
  picks one; zones set `Art.kind` around blocks of building code.
- Next art steps: enemies and bosses as baked models in the same style, then
  hand-built props (ruins, gates, mine entrance) and more distinct skies.

## Roadmap (in order)

### 0. Hero character — *done (preview 2)*
- Model: horned helm, face with blinking eyes, braided beard, gorget,
  sunburst tabard, spiked pauldrons, knee guards, gauntlets, belt pouches,
  a two-part cape and a greatsword sheathed on the back.
- Animation: breathing idle, head turns, wide stance and knee dip on swings,
  cast pulses, flinch when hit, falling when defeated, and a cheer with a
  golden burst on level up.
- Hero sheet (top bar, "Hero"): editable name (saved), rotating 3D portrait,
  attributes, and eight empty equipment slots (Head, Shoulders, Chest, Hands,
  Legs, Feet, Weapon, Trinket) ready for gear sets.

### 1. Foundation
1. **Zone progression** — *done (preview 3)*. Each zone has its own enemies,
   a mini boss on every 5th wave and a unique trophy that unlocks the next zone.

   | # | Zone | Enemies | Mini boss | Trophy (unlocks next) | Loot |
   | - | --- | --- | --- | --- | --- |
   | 1 | Hollowfang Crypt | gloomlings | Hollowfang Brute | Brute's Fang | Ember Shard |
   | 2 | Thornwild Hollow | bramblekin | Old Mossback | Heartwood Seed | Wildheart Petal |
   | 3 | Emberfall Caldera | cinder imps | Magmaw the Molten | Molten Core | Cinderstone |
   | 4 | Frostveil Peaks | frostlings | Rimeclaw | Frozen Crown | Rime Crystal |

   - Each zone remembers its own wave. Enemy strength and rewards use
     `wave + 10 x tier`, so each new zone starts noticeably harder.
   - Trophies are kept forever and never sold; losing a fight drops back one wave.
   - Adding a zone: a row in `Game.COMBAT_ZONES`, an enemy kind in `enemy.gd`,
     and a scenery script extending `zones/arena.gd`.
2. **Gear sets** — *done (preview 4)*. Every combat zone drops pieces of its
   own 8-piece set (one per slot). Wearing 2 or 4 pieces unlocks bonuses.

   | Set | Zone | Leans to | 2 pieces | 4 pieces |
   | --- | --- | --- | --- | --- |
   | Gravewarden | Hollowfang Crypt | health | +10% maximum health | Frost Nova every 3rd cast (was 4th) |
   | Thornweave | Thornwild Hollow | health | Double health regeneration | Thorns: attackers take 30% of their damage |
   | Cinderforged | Emberfall Caldera | spell power | +15% spell power | Firebolts splash 40% onto nearby foes |
   | Rimebound | Frostveil Peaks | crit | +8% critical strike | Starcaller's Wrath every 5th cast (was 7th) |

   - Drops: 8% per normal kill (doubled during a Starfall Surge), always from a
     mini boss. Item level = the zone's effective wave.
   - Rarity: Common, Uncommon (x1.3 stats), Rare (x1.7), Epic (x2.2). Bosses
     roll Uncommon or better.
   - Stats: spell power, health, crit and haste (faster casting). Each set
     favours its own stat; weapons lean to spell power, trinkets to haste.
   - Equipped pieces recolour the hero's armour and the staff's glow and bolts.
   - Hero sheet: set bonus tracker, a 60-slot gear bag (click to equip,
     ▲ marks upgrades), *Equip best* (prefers completing set bonuses) and
     *Sell spare gear*. A full bag auto-sells its weakest piece.
   - Offline combat finds gear too (up to 10 pieces per absence).

### 2. Depth
1. **Party of companions.** A tank, a healer and a damage dealer who fight
   automatically, each with a small talent tree.
2. **Professions.** Gathering and crafting that progress idly, with gathering
   feeding crafting (for example, mining feeds blacksmithing).

### 3. Reasons to come back
1. **Offline expeditions.** 1 to 8 hour runs that return a loot report and a
   story log.
2. **Daily and weekly quests.**
3. **World bosses** on a timer, with bonus rewards for being online.

### 4. Long game
1. **Rebirth.** Reset levels in exchange for a permanent bonus currency.

## Current state (preview 4)

- Skills: Woodcutting (Elderwood Grove), Mining (Cinderdeep Mine),
  Fishing (Mirrorlake Shore), Combat (Hollowfang Crypt).
- Combat: four zones (see Zone progression), a mini boss every 5th wave; spells are
  Firebolt, Frost Nova (every 4th cast) and Starcaller's Wrath (every 7th).
- World event: Starfall Surge every 5 minutes for 60 seconds (2x XP and loot).
- Gear: four 8-piece sets with 2- and 4-piece bonuses (see Gear sets).
- Offline progress up to 8 hours; autosave every 10 seconds.
- Crafting skills (Smithing, Cooking, Enchanting) are placeholders.
