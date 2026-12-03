# Asset Licenses & Attribution Register

This document tracks all external graphic, audio, and font assets used in the project, their licensing terms, origin, and replacement roadmap for standalone/commercial publication.

---

## 1. Asset Inventory & Status

| Category | Item / Path | Source / Author | License / Status | Intended Use & Replacement Plan |
| :--- | :--- | :--- | :--- | :--- |
| **Fonts** | `unavo5pb-webfont` / `pixel_cyrnormal` | Construct 2 MiniDayZ asset | Proprietary fan-use | Free for non-commercial fan evaluation; must be replaced with SIL Open Font License (OFL) pixel font (e.g., *m5x7*, *Press Start 2P*, *ThaleahFat*) for public distribution. |
| **Sprites - Buildings** | `asset/images/building/*.png` | MiniDayZ 1.4.1 (Bohemia Interactive fan mod) | Fair-use / Educational non-commercial | Used during development. Architecture is separated into modular scenes so custom pixel art tilesets can replace textures 1:1. |
| **Sprites - Characters** | `asset/images/character/*.png` | MiniDayZ 1.4.1 / 011eh repo | Fair-use / Educational non-commercial | Modular layering system (`Skin`, `Clothes`, `Pants`, etc.) allows dropping in CC0 or custom sprite sheets without altering animation code. |
| **Sprites - Weapons & Items** | `asset/images/equipment/`, `asset/images/item/` | MiniDayZ 1.4.1 / 011eh repo | Fair-use / Educational non-commercial | All item data is driven by Godot `.tres` resources. Textures can be swapped individually per item resource. |
| **Sprites - Zombies & Animals** | `asset/images/zed/`, `wolf`, `deer` | MiniDayZ 1.4.1 | Fair-use / Educational non-commercial | Z-sorting, collision, and animation state machine decouples sprite frames from behavioral logic. |
| **Audio - Weapons & Ambience** | `asset/media/*.ogg` | MiniDayZ 1.4.1 / MeterPreter57 | Fair-use / Educational non-commercial | Can be replaced with CC0 / Sonniss GDC audio packs / Freesound CC-BY audio without code modifications via `AudioManager`. |
| **Engine Code** | GDScript & Godot Architecture | Custom developed for this project | MIT License | 100% original, fully permissive. |

---

## 2. Permitted Replacement Open-Source Repositories

When transitioning from the reverse-engineered prototype to an original standalone commercial release:

1. **Pixel Art Character & Tilesets**:
   - Kenney Survival Kit (CC0 1.0 Universal) - https://kenney.nl/assets
   - OpenGameArt 2D Survival Assets (CC-BY / CC0) - https://opengameart.org/
   - Custom in-house pixel art created specifically for the project.
2. **Audio & Sound Effects**:
   - Sonniss Annual GDC Game Audio Archives (Royalty Free, Commercial Use)
   - Kenney Audio Kits (CC0)
3. **Fonts**:
   - Google Fonts (SIL Open Font License 1.1): *Silkscreen*, *VT323*, *Pixelify Sans*
