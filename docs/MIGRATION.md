# Mini DayZ: Migration & Technical Audit Matrix

## 1. Technical Audit Comparison Matrix

| FEATURE | SOURCE A (`MiniDayZ-PC`) | SOURCE B (`011eh/minidayz`) | BEST IMPLEMENTATION | ACTION FOR NEW GODOT PROJECT |
| :--- | :--- | :--- | :--- | :--- |
| **Engine Core** | Construct 2 (HTML5 / c2runtime.js / WebGL) | Godot 4.x (`project.godot`) | **SOURCE B (Godot 4)** | Adopt Godot 4 foundation; clean up configuration and eliminate broken autoload references. |
| **Player Controller** | 8-directional movement, Construct 2 event logic | `CharacterBody2D` with velocity smoothing & physics step | **SOURCE B** | Use `CharacterBody2D`, refine acceleration/friction curves to match original feel. |
| **Character Visuals** | Single-frame sprite compositing in C2 | Layered sprites (`Skin`, `Clothes`, `Pants`, `Helmet`, `Vest`, `Backpack`, `Weapon`) with `AnimationTree` | **SOURCE B** | Retain SOURCE B's layered rendering and 8-direction blend spaces. |
| **Input System** | Hardcoded DOM keyboard & mouse events | Godot `InputMap` (with some hardcoded mouse pos) | **Hybrid / Refactored** | Build unified `InputManager` reading from `InputMap` actions to support both Keyboard/Mouse and Gamepads/Switch. |
| **Inventory System** | Flat array string save format (`save.split(",")`) | Godot `Control` UI, slot system, drag-and-drop, card UI | **SOURCE B + Source A specs** | Adopt SOURCE B's `PlayerInventory` & UI, fix `setup()` call signature bugs, wire up drop/split/use signals. |
| **Item Definitions** | 62+ general items, 17 ranged, 10 melee, 16 helmets, 14 jackets, 7 pants, 4 vests, 8 backpacks in C2 data | 150+ `.tres` `Resource` files (`RangedWeaponResource`, `StatusItemResource`, etc.) | **SOURCE B** | Migrate SOURCE B's `.tres` resources directly; verify weapon damage/spread match SOURCE A data. |
| **Survival Status** | Health, Hunger, Thirst, Temp, Blood, Bleeding, Sickness in C2 variables | `PlayerStatus` (`CharacterStatus`) with restoration timer | **SOURCE B + Source A balance** | Adopt `PlayerStatus` mechanics; incorporate exact difficulty multipliers from SOURCE A (Novice 1.0x, Regular 1.25x, Veteran 1.75x). |
| **Procedural World** | 16x16 block grid, 17x17 tiles (60px), road graph connecting settlements, 1/9 water blocks | `ground.gd` with deterministic seed, settlement placement, `TileMapLayer` terrain autotile | **SOURCE B** | Port SOURCE B's `ground.gd` world generator, refactor to chunk-based streaming to eliminate monolithic generation lag. |
| **Road Network** | Straight line paths connecting first 2 towns per row/col, junctions | Graph calculation with `LOCATION_ARMS` connecting roads into town centers | **SOURCE B** | Use SOURCE B's road generation with `set_cells_terrain_connect`. |
| **Buildings & Interiors** | 40+ buildings with hiding roofs and wall collisions | 40+ `.tscn` scenes with `Inside`, `Outside` roof, `InteriorArea`, `VisibleNotifier2D` | **SOURCE B** | Migrate all 40+ building scenes; fix naming (`buliding` -> `building`), add item loot marker positions. |
| **Loot Spawning** | Building/trunk respawn timer (600s), location-specific drop pools | Location template slots with item instantiation | **Hybrid (New System)** | Build data-driven `LootSystem` using weighted tables (Residential, Military, Medical, Industrial, Hunting). |
| **Zombie AI & Combat** | Normal, Army, Fast Crawler; 1000px hear radius, sight cone, sound detection, chase, attack | Sprite sheets and audio present; ZERO AI scripts written | **SOURCE A logic -> New Godot AI** | Implement Godot FSM AI (`Idle`, `Wander`, `Chase`, `Attack`, `Hurt`, `Dead`) with hearing radius & navigation. |
| **Animal & Hostile NPC** | Wolves (pack hunters), Deer (flee), Bandits (ranged shoot) | Assets present; ZERO AI scripts written | **SOURCE A logic -> New Godot AI** | Implement `AnimalAI` (Wolf aggro, Deer flee) and `BanditAI` (ranged combat against player and zeds). |
| **Combat & Shooting** | Spread (min/max), recoil, wear per shot, hitscan raycasts | Stats defined in `.tres`, but firing & projectile systems missing | **New Godot Combat System** | Implement `CombatManager` with Raycast2D/bullet tracer, weapon spread expansion while moving, reload timers, and recoil. |
| **Day / Night Cycle** | 720s (12 min) period, night cold modifier, ambient audio switch | Missing in Source B | **SOURCE A logic -> New Godot System** | Build `DayNightCycle` with `CanvasModulate` gradient and temperature impact. |
| **Weather System** | 360s rain check, rain loop sound, roof rain muffling, cold debuff | Missing in Source B | **SOURCE A logic -> New Godot System** | Build `WeatherSystem` with `GPUParticles2D`, shelter detection, and temperature debuff. |
| **Save / Load System** | Comma-separated flat string in `localStorage["/sp_save"]` | Missing in Source B | **New Godot System** | Build robust, versioned JSON save system (`save_version: 1`) storing world seed, time, player inventory, and loot state. |
| **Audio & SFX** | 238 sounds in `media/` (footsteps by terrain, weapons, zeds, ambience) | Subset imported in `asset/media/` | **Hybrid** | Create comprehensive `AudioManager` with audio buses (Master, SFX, Ambient, Music) and positional 2D audio. |

---

## 2. Action Plan Summary

### What to Keep from SOURCE B:
1. `environment/building/*.tscn`: The 40+ building scenes are exceptionally well modeled with exterior roofs, collision polygons, and interior areas.
2. `item/res/**/*.tres`: 150+ item and weapon resource files already mapped with stats and sprites.
3. `character/player/`: Character sprite layering system and `AnimationTree` with 8-directional blend spaces.
4. `environment/ground.gd`: The core procedural world grid and road connecting math.

### What to Port / Reverse-Engineer from SOURCE A:
1. Zombie behavior, damage values (Zed fast: 6, Zed normal: 9, Zed army: 13, Wolf: 8-10), and hearing radius (1000px).
2. Day/Night cycle parameters (720s) and Weather (360s).
3. Survival balance: difficulty multipliers (Novice: 1.0x, Regular: 1.25x, Veteran: 1.75x) and temperature drops (Rain: 1-3/tick, Night: up to 3/tick).
4. Full sound library (238 audio files covering terrain footsteps, reloads, environment loops).

### What to Build from Scratch:
1. `ChunkManager` for streaming world tiles around the player instead of monolithic generation.
2. Complete Finite State Machine (FSM) for Zombie AI, Animal AI, and Bandit NPC AI.
3. `CombatSystem` handling raycast shooting, spread dynamics, melee hits, and blood particles.
4. `DayNightCycle` & `WeatherSystem` with `CanvasModulate` ambient lighting.
5. Versioned JSON `SaveManager` (`save_version: 1`).
6. Input Abstraction Layer for PC and Nintendo Switch gamepad controls.
