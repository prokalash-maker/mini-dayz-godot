# Mini DayZ: Architecture Specification

## 1. Executive Summary

This document defines the architecture of the new, standalone Godot 4 survival game built on the technical foundation and reverse-engineered game design of two source projects:
- **SOURCE A**: `MeterPreter57/MiniDayZ-PC` (Original Construct 2 runtime, game data, 724 sprite sheets, 238 sound assets, balance tables).
- **SOURCE B**: `011eh/minidayz` (Godot 4 project with building scenes, procedural map generation, item resources, and character animation tree).

The target engine is **Godot 4.7+ (Forward+ / Compatibility renderer)**, targeting **PC (Windows/Linux/macOS)** first, with strict architectural constraints designed for seamless future adaptation to **Nintendo Switch**.

---

## 2. Core Architectural Principles

1. **Strict Engine Separation**: Zero HTML5/Canvas/DOM dependencies. All visuals use native Godot nodes (`Sprite2D`, `TileMapLayer`, `CharacterBody2D`, `CanvasModulate`, `PointLight2D`, `GPUParticles2D`).
2. **Modular Decoupling**: No monolithic `Game.gd` (forbidden by design). Every domain (Player, Inventory, Combat, AI, World Generation, Survival, Day/Night, Weather, Audio, Save) is encapsulated in dedicated managers and components.
3. **Data-Driven Architecture**: All items, weapons, loot tables, and enemy configurations are declared as Godot `Resource` (`.tres`) files or structured JSON tables, enabling rapid balancing and modding.
4. **Input Abstraction**: All gameplay systems read actions exclusively from Godot's `InputMap` (`move_left`, `aim`, `attack`, `reload`, `interact`, `inventory`, etc.). No direct hardware queries (`KEY_W`, mouse raw positions without viewport transformation), ensuring seamless gamepad/Nintendo Switch Joy-Con support.
5. **Console/Switch-Friendly Performance**:
   - Chunk-based world streaming to keep active nodes within strict memory limits (<500MB).
   - Visibility culling (`VisibleOnScreenNotifier2D`) on all static buildings and entities.
   - Multi-layer `TileMapLayer` with texture atlases to minimize draw calls (<100 draw calls per frame).
   - Distance-throttled AI updates (idle distant entities update tick rate at 5 Hz instead of 60 Hz).

---

## 3. Directory Layout

The project structure is organized as follows:

```
project/
├── project.godot
├── scenes/
│   ├── main/
│   │   ├── main.tscn               # Root game launcher & scene manager
│   │   └── game_world.tscn         # Primary playable world container
│   ├── world/
│   │   ├── ground.tscn             # Procedural terrain & road TileMapLayers
│   │   ├── chunk.tscn              # Streaming chunk node
│   │   └── environment_effects.tscn # Day/night & weather canvas modulates
│   ├── player/
│   │   ├── player.tscn             # CharacterBody2D with animated sprite layers
│   │   └── camera.tscn             # Camera2D with deadzone and shake
│   ├── entity/
│   │   ├── zombie/
│   │   │   ├── zed_normal.tscn
│   │   │   ├── zed_fast.tscn
│   │   │   └── zed_army.tscn
│   │   ├── animal/
│   │   │   ├── wolf.tscn
│   │   │   └── deer.tscn
│   │   └── npc/
│   │       └── bandit.tscn
│   ├── building/                   # 40+ modular building scenes
│   ├── item/
│   │   ├── world_item.tscn         # Pickable ground item with highlight Area2D
│   │   └── bullet.tscn             # Hitscan / fast projectile
│   └── ui/
│       ├── hud.tscn                # Health, hunger, thirst, temp, ammo bars
│       ├── inventory_menu.tscn     # Grid inventory, gear slots, drop area
│       ├── action_menu.tscn        # Use, eat, drink, tear, repair context menu
│       └── debug_overlay.tscn      # Performance, coordinates, chunk view
├── scripts/
│   ├── core/
│   │   ├── game_manager.gd
│   │   ├── input_manager.gd
│   │   └── event_bus.gd            # Global decoupled signals
│   ├── player/
│   │   ├── player_controller.gd
│   │   ├── player_inventory.gd
│   │   └── player_state_machine.gd
│   ├── survival/
│   │   ├── survival_status.gd      # Health, hunger, thirst, temp, bleeding
│   │   └── status_effects.gd
│   ├── ai/
│   │   ├── ai_controller.gd        # Base FSM for all hostile/neutral entities
│   │   ├── zombie_ai.gd
│   │   ├── animal_ai.gd
│   │   └── bandit_ai.gd
│   ├── combat/
│   │   ├── combat_manager.gd
│   │   ├── weapon_handler.gd
│   │   └── damage_info.gd
│   ├── world/
│   │   ├── world_generator.gd      # Seed-based procedural map generation
│   │   ├── road_generator.gd       # Graph-based settlement connector
│   │   ├── chunk_manager.gd        # Dynamic chunk streaming around player
│   │   ├── day_night_cycle.gd      # 12-minute cycle with ambient modulation
│   │   └── weather_system.gd       # Rain, fog, temperature calculation
│   ├── loot/
│   │   ├── loot_system.gd          # Weighted table spawner
│   │   └── loot_table.gd
│   └── save/
│       ├── save_manager.gd         # Versioned JSON save/load system
│       └── save_data.gd
├── resources/
│   ├── items/                      # StatusItemResource, GearResource, etc.
│   ├── weapons/                    # RangedWeaponResource, MeleeWeaponResource
│   ├── loot_tables/                # Location-based drop tables
│   └── tiles/                      # TileSet resources
├── assets/
│   ├── images/
│   ├── audio/
│   └── fonts/
└── docs/                           # Documentation specifications
```

---

## 4. System Interconnections & Data Flow

```mermaid
flowchart TD
    subgraph Inputs
        KB[Keyboard & Mouse] --> IM[InputManager]
        GP[Gamepad / Joy-Con] --> IM
    end

    subgraph Core Engine
        IM --> PC[PlayerController]
        PC --> PSM[PlayerStateMachine]
        PC --> WH[WeaponHandler]
        
        EB[EventBus Global Signals]
        
        SS[SurvivalStatus] -->|Health / Hunger / Thirst / Temp| HUD[HUD & UI]
        WH -->|Fire / Melee / Reload| CS[CombatManager]
        CS -->|Apply Damage| AI[Zombie & NPC AI]
        CS -->|Sound Radius 1000px| AI
        
        WG[WorldGenerator Seed] --> CM[ChunkManager]
        CM -->|Stream in / out| WNodes[Active World Chunks & Buildings]
        CM -->|Spawn on Load| LS[LootSystem]
        CM -->|Spawn Entities| AI
        
        DN[DayNightCycle] -->|Ambient Light / Cold| Env[Environment & CanvasModulate]
        WS[WeatherSystem] -->|Rain / Cold| Env
        DN -->|Night Temp Drop| SS
        WS -->|Rain Temp Drop| SS
        
        SM[SaveManager] <-->|Serialize / Deserialize| PC
        SM <-->|World Seed & Time| WG
        SM <-->|Container States| LS
    end
```

---

## 5. Switch Adaptability Strategy

1. **Memory Budget**: Target max 450 MB working set.
2. **Chunk Grid**: 16x16 blocks of 17x17 tiles (tile size 60px = 1020px block). At 1080p or 720p (Switch Handheld), only a 3x3 block radius (3060px x 3060px) needs active physics bodies and collision shapes.
3. **Texture Atlas**: All tiles and sprites packed into 2048x2048 atlases.
4. **Input Mapping**: Analog stick navigation with customizable deadzones, bumper/trigger weapon aiming and shooting, D-pad quick-slots.
