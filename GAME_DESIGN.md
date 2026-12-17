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
1. **Zone progression.** Each zone has its own enemies, a mini boss and a
   unique drop that unlocks the next zone.
2. **Gear sets.** Equipping 2 or 4 pieces of one set unlocks a special effect.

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

## Current state (preview 1)

- Skills: Woodcutting (Elderwood Grove), Mining (Cinderdeep Mine),
  Fishing (Mirrorlake Shore), Combat (Hollowfang Crypt).
- Combat: endless waves of gloomlings, a boss every 5th wave; spells are
  Firebolt, Frost Nova (every 4th cast) and Starcaller's Wrath (every 7th).
- World event: Starfall Surge every 5 minutes for 60 seconds (2x XP and loot).
- Offline progress up to 8 hours; autosave every 10 seconds.
- Crafting skills (Smithing, Cooking, Enchanting) are placeholders.
