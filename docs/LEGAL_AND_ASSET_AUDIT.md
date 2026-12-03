# Legal and Asset Audit Report

## 1. Legal Notice & Intellectual Property Boundaries

### 1.1 Trademarks and Names
- **"DayZ" and "Mini DayZ"** are registered trademarks of **Bohemia Interactive a.s.**
- The final title of this project must **NEVER** use "DayZ" or "Mini DayZ" in its commercial, public release, or console submission. A distinct, proprietary title (e.g. *Survive 2D*, *Dead Ground*, *Wasteland Wanderer*) must be utilized.
- All references in this codebase to "MiniDayZ" are strictly historical and architectural references to the fan repositories used as reverse-engineering baselines.

### 1.2 Origin of Baseline Repositories
1. **SOURCE A (`MeterPreter57/MiniDayZ-PC`)**:
   - An unofficial web/PC preservation and modding framework of Mini DayZ 1.4.1 (originally published by Bohemia Interactive in 2017).
   - Contains extracted game data (`data.js`), sprite atlas images, and compressed sound files.
   - Legal status: Fan preservation / unendorsed reverse-engineering.

2. **SOURCE B (`011eh/minidayz`)**:
   - An educational Godot fan recreation by GitHub user `011eh`.
   - Explicit disclaimer in README:
     > *"Please note that this project is not an official Mini DAYZ game or its derivative work, nor is it authorized or endorsed by the original author or copyright holder. This project is only a fan work for learning and entertainment purposes."*

---

## 2. Asset Classification and Replacement Roadmap

To prepare this project for a fully legal, commercial release on PC and Nintendo Switch, the project strictly isolates **Logic**, **Data**, and **Presentation/Assets**:

```mermaid
graph TD
    A[Game Architecture & Logic: 100% Original Godot Code] --> B[Data Layer: Generic JSON / Godot .tres Resources]
    B --> C[Presentation Layer: Sprites, Audio, Fonts]
    
    subgraph Legal Safety Strategy
        C --> D[Development Phase: Fair-Use Fan Assets for Testing]
        C --> E[Release Phase: Swap with Original / CC0 Assets via Resource Paths]
    end
```

### 2.1 Code & Algorithms
- **Copyrightability**: Game mechanics, rules, and mathematical formulas (e.g., probability tables, thirst rate calculations, grid layouts) are **not copyrightable** under international copyright law (see *Tetris Holding, LLC v. Xio Interactive, Inc.*).
- **Implementation**: Every line of GDScript in this new project is written freshly for Godot 4.7+, ensuring 100% code copyright ownership.

### 2.2 Visual and Audio Assets
- All original Bohemia Interactive pixel art and sounds present in development builds are strictly categorized as **TEMPORARY DEV ASSETS**.
- The resource structure in Godot (`res://resources/items/*.tres`, `res://assets/images/`, etc.) allows hot-swapping any sprite or sound file without altering a single line of game logic.

### 2.3 Nintendo Switch Submission Requirements
Nintendo requires full proof of ownership or valid commercial licenses for every asset bundled in a submission package:
1. No trademarked or fan-extracted assets may exist in `res://`.
2. All audio must be original or backed by signed commercial license certificates.
3. All fonts must have valid OFL or commercial desktop/embedded licenses.
4. Clean build verification: automated script checking for zero references to unapproved external assets.
