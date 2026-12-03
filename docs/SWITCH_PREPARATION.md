# Nintendo Switch Technical Preparation Guide

## 1. Hardware Overview & Constraints

The Nintendo Switch architecture differs significantly from standard desktop PC environments. While the primary immediate goal is a stable, feature-complete PC build, all architecture in this project is built to comply with Nintendo Switch hardware requirements from day one.

| Metric | PC Target (Development) | Nintendo Switch (Handheld) | Nintendo Switch (Docked) |
| :--- | :--- | :--- | :--- |
| **Resolution** | 1920x1080 (or arbitrary) | 1280x720 | 1920x1080 |
| **Framerate Target**| 60 - 144 FPS | Solid 60 FPS | Solid 60 FPS |
| **Available RAM** | 8 - 32 GB | 4 GB LPDDR4 total (~3.2 GB available for game process) | 4 GB LPDDR4 total (~3.2 GB available for game process) |
| **Draw Calls / Frame**| Unlimited (> 1000) | Strictly < 150 | Strictly < 200 |
| **CPU Architecture**| x86_64 Multi-core high-freq | 4x ARM Cortex-A57 @ 1.02 GHz | 4x ARM Cortex-A57 @ 1.02 GHz |
| **Renderer** | Forward+ / D3D12 / Vulkan | Compatibility (OpenGL ES 3.0 / Vulkan) | Compatibility / Vulkan |

---

## 2. Architectural Pillars for Switch Readiness

### 2.1 Chunk-Based World Streaming
- **The Problem**: A monolithic 272x272 tile world (16,320px x 16,320px) instantiates thousands of collision shapes, visible nodes, and sprite items at once, causing CPU bottlenecks and high memory usage on ARM processors.
- **The Solution**: 
  - The world is partitioned into 16x16 blocks of 17x17 tiles (1020px x 1020px per block).
  - Only a **3x3 block radius** centered around the player is actively loaded into the scene tree with physics collision and active processing.
  - Chunks outside the active radius are serialized to memory/disk and freed from the active scene tree.

### 2.2 Input Abstraction Layer
- Direct reading of keyboard keys (`Input.is_key_pressed(KEY_W)`) or raw mouse coordinates is strictly prohibited in gameplay scripts.
- All actions are queried through virtual action names:
  - `move_left`, `move_right`, `move_up`, `move_down` (Analog Left Stick / D-Pad / WASD)
  - `aim_left`, `aim_right`, `aim_up`, `aim_down` (Right Stick / Mouse Aim)
  - `attack` (Right Trigger R2 / Left Mouse Button)
  - `aim` (Left Trigger L2 / Right Mouse Button)
  - `interact` (A Button / Key E)
  - `reload` (Y Button / Key R)
  - `inventory` (X Button / Key Tab or I)
  - `quick_slot_1..4` (D-Pad / Keys 1..4)

### 2.3 Object Pooling & AI Throttling
- **Entity Pooling**: Bullet projectiles, blood splatter particles, and dropped item base nodes are pooled in an `ObjectPool` rather than repeatedly instantiated and freed.
- **AI Throttling**:
  - Distance < 500px: 60 Hz physics processing and state evaluation.
  - Distance 500px - 1500px: 10 Hz navigation and logic processing.
  - Distance > 1500px: AI processing suspended; entities enter hibernate state.

### 2.4 Draw Call & Atlas Optimization
- All environment decorations, terrain grass, water, and road tiles share single `TileSet` atlases.
- Character equipment sprites (`Clothes`, `Pants`, `Vest`, `Backpack`, `Weapon`) are aligned to uniform grid dimensions so that batch rendering groups them together in minimal draw calls.

---

## 3. Profiling & Transition Checklist

When transitioning from the verified PC build to the console build:

1. **Switch Renderer to Compatibility (GLES3/Vulkan Mobile)**:
   Ensure shaders and materials have fallback compatibility profiles without desktop-only shader features.
2. **Godot Monitor Verification**:
   - `Performance.TIME_FPS` >= 60.
   - `Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME` < 150.
   - `Performance.RENDER_TOTAL_OBJECTS_IN_FRAME` < 500.
3. **Controller UI Navigation**:
   Ensure all inventory grids, action menus, and dialogs can be fully traversed and operated via gamepad focus and D-Pad without any mouse input requirement.
