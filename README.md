<div align="center">
  <img src="asset/images/gui/menu/minidayz_logo.png" alt="Mini DayZ: Survival Logo" width="420" />

  # Mini DayZ: Survival (Godot 4.7)

  **2D Top-Down Zombie Survival для ПК и Nintendo Switch (ARM64 Homebrew)**

  [![Godot Engine](https://img.shields.io/badge/Godot-4.7-478CBF?logo=godotengine&logoColor=white)](https://godotengine.org/)
  [![Language](https://img.shields.io/badge/Language-GDScript%202.0-355570)](https://docs.godotengine.org/)
  [![Platform](https://img.shields.io/badge/Platform-PC%20%7C%20Nintendo%20Switch-E60012?logo=nintendoswitch&logoColor=white)](#-сборка-под-nintendo-switch)
  [![Tests](https://img.shields.io/badge/Headless%20Tests-52%2F52%20Passing-2EA44F)](#-тестирование)
  [![Renderer](https://img.shields.io/badge/Renderer-GL%20Compatibility-informational)](#-особенности-и-системы)

</div>

---

## О проекте

**Mini DayZ: Survival** — порт и глубокое развитие классического пиксельного выживания Mini DayZ на движке **Godot 4.7** (строго типизированный **GDScript 2.0**, рендерер `gl_compatibility` с попиксельной фильтрацией). Проект ориентирован как на настольный запуск на Windows/PC, так и на портативный **Nintendo Switch (ARM64)** с полной поддержкой геймпада.

* **211** скриптов GDScript 2.0 (без C#/.NET зависимостей)
* **203** игровых и тестовых сцен `.tscn`
* **52** автоматизированных headless-теста (`52 / 52 Passing`)

---

## Особенности и системы

### Процедурный мир и атмосфера
* **Генерация островов 28×28 блоков:** деревни, крупные города, военные базы, госпитальные и пожарные комплексы, дорожная сеть, водоёмы и секретные точки интереса (`SecretTank`, `MonolithSite`, `SecretPOI`, упавшие самолёты и вертолёты).
* **Подземные бункеры:** входы по ключ-карте, внутренние локации, военные ящики и зоны биозаражения (`BiowasteZone`).
* **Чанковый стриминг (`ChunkManager`):** активация и выгрузка удалённых объектов для стабильных 60 FPS на Switch.
* **Погода и время суток:** плавный цикл дня и ночи (`DayNightCycle`), дождь, шторм со вспышками молний и громом (`WeatherSystem`), динамическое освещение `PointLight2D`.

### Выживание и механики в духе Project Zomboid
* **Статус персонажа (`PlayerStatus`):** здоровье/кровь, голод, жажда, температура тела, выносливость (стамина), кровотечение, заражение и кашель, выдающий шум врагам.
* **Укрытия и лагеря:** защита от холода внутри зданий, установка палаток (`CivilianTent`) с отдыхом и восстановлением, разведение костров (`Fireplace`) для согрева, кипячения и очистки воды.
* **Промысел и крафт:** сбор ягод (`ForageInteraction`), рубка деревьев, рыбалка у воды, крафт снаряжения, разбор и распил оружия (`ItemActionTable`).
* **Безопасный инвентарь:** перенос содержимого карманов и рюкзаков при переэкипировке и крафте без потери лута.

### Бой, ИИ и укрепления
* **ИИ-фракции (`BaseAI`):** обычные и быстрые зомби, крикуны (Screamer), враждебные бандиты, хищники (волки) и дружественные выжившие с торговлей (`TradeModal`) и квестами.
* **Честная баллистика и стелс:** пули, ближний бой и лазерный прицел блокируются стенами зданий; у врагов реализованы конус обзора, проверка линии видимости (LOS) и реакция на шум выстрелов/ловушек/кашля.
* **Взрывчатка и ловушки:** осколочные гранаты, коктейли Молотова (`FirePatch`), сигнальные ракеты (`FlareEntity`), капканы, противопехотные мины, колючая проволока, деревянные баррикады и укрепление дверей.

### Транспорт, прогрессия и интерфейс
* **Транспорт:** исправные машины (`DrivableVehicle`) с ночными фарами, заправкой бензином (`ID 31`) и ремонтом (`ID 32`), а также слив бензина из открытых брошенных автомобилей (`Vehicle.siphon_gas()`).
* **Прогрессия:** 4-уровневая эвакуация между островами на лодке по ключ-карте, система перков (`PerkManager`), разблокируемые стартовые персонажи (`CharacterManager`) и полное сохранение состояния (`SaveManager`).
* **Интерфейс:** HUD с быстрыми уведомлениями, миникарта с туманом войны и маяками, радиальное колесо быстрого доступа (`RadialFastWheel`), меню паузы и экран статистики после смерти.

---

## Управление (ПК и Геймпад / Nintendo Switch)

Все действия настроены в [`project.godot`](project.godot) и поддерживают переключение подсказок в [`PlatformManager`](scripts/core/platform_manager.gd):

| Действие | Клавиатура / Мышь | Геймпад / Switch |
| :--- | :---: | :---: |
| Движение | `W` `A` `S` `D` / Стрелки | Левый стик / D-Pad |
| Спринт | `Shift` | L3 (нажатие левого стика) |
| Прицеливание | `ПКМ` | Left Trigger / ZL |
| Выстрел / Атака | `ЛКМ` | Right Trigger / ZR |
| Взаимодействие (лут, двери, авто) | `E` | `A` / Bottom Face (`Button 0`) |
| Быстрый подбор | `F` | `X` (`Button 2`) |
| Перезарядка | `R` | `X` (`Button 2`) |
| Инвентарь и крафт | `Tab` / `I` | `Y` (`Button 3`) |
| Быстрое колесо | `Q` | Right Trigger / Button 9 |
| Миникарта | `M` | `L` / Left Shoulder (`Button 4`) |
| Перки | `P` | Select / Minus (`Button 7`) |
| Быстрые слоты / Оружие | `1`, `2`, `3`, `4` | D-Pad / `Weapon Cycle` |
| Пауза | `Esc` | Start / Plus (`Button 6`) |

---

## Структура проекта

```text
mini-dayz-godot/
├── asset/                  # Спрайты, иконки, шрифты и аудио (.ogg)
├── character/player/       # Игрок, инвентарь, автоприцел и область обнаружения
├── docs/                   # Техническая документация и справочники
├── environment/            # Карта (Ground), здания, двери, деревья, брошенные авто
├── gui/                    # Инвентарь, слоты, крафт, статус-бары
├── item/                   # База предметов, оружие, модификации, ItemActionTable
├── mechanics/              # Базовые классы взаимодействия (InteractionArea)
├── scenes/                 # Игровые сцены (мир, ИИ, боевые эффекты, UI, транспорт)
├── scripts/
│   ├── ai/                 # BaseAI, ZombieAI, BanditAI, SurvivorAI, AnimalAI, AISpawner
│   ├── combat/             # CombatManager, FirePatch, FlareEntity, ThrownGrenade
│   ├── core/               # EventBus, GameState, AudioManager, PlatformManager, CharacterManager
│   ├── environment/        # Бункеры, ловушки, палатки, костры, биозаражение, колонки
│   ├── save/               # SaveManager (сериализация мира, игрока, авто, бункера)
│   ├── skills/             # PerkManager и дерево перков
│   ├── survival/           # SurvivalSystem
│   ├── ui/                 # HUD, MinimapUI, RadialFastWheel, PauseMenu, MainMenu, TradeModal
│   ├── vehicle/            # DrivableVehicle
│   └── world/              # GameWorld, ChunkManager, DayNightCycle, WeatherSystem, LootSystem
├── shaders/                # Шейдеры (силуэт за зданиями и др.)
├── status/                 # CharacterStatus, PlayerStatus
├── tests/                  # 52 автотеста (физика, ИИ, инвентарь, мир, геймпад, Wave 10–21)
├── CODEX.md                # Аудиторский кодекс проекта и дорожная карта
├── AGENTS.md               # Стандарты разработки и правила типизации GDScript 2.0
└── build_switch.ps1        # Скрипт сборки пакета под Nintendo Switch ARM64
```

---

## Запуск и разработка (PC)

1. Установите **Godot Engine 4.7.x** (подойдёт стандартная сборка, C#/.NET не требуется).
2. Быстрый старт на Windows:
   * Запуск игры: [`run-game.bat`](run-game.bat)
   * Открытие в редакторе Godot: [`edit-project.bat`](edit-project.bat)
   *(при необходимости укажите свой путь к `Godot_v4.7...exe` в `.bat` файле или откройте [`project.godot`](project.godot) напрямую через Godot Project Manager).*

---

## Тестирование

Все тестовые сцены находятся в каталоге [`tests/`](tests/) и запускаются в headless-режиме через консольный бинарник Godot:

```powershell
# Общий регрессионный сьют
Godot_console.exe --headless --path . --scene res://tests/test_all_fixes.tscn

# Комплексный тест Wave 21 (баллистика сквозь стены, взрывчатка, ИИ, UI, авто, сохранения)
Godot_console.exe --headless --path . --scene res://tests/test_wave21_full_audit_fixes.tscn

# Инвентарь, крафт и геймпад Switch
Godot_console.exe --headless --path . --scene res://tests/test_wave18_inventory_crafting.tscn
Godot_console.exe --headless --path . --scene res://tests/test_switch_controller_and_ui.tscn
```

> Актуальный статус регрессионного прогона: **52 / 52 сцены пройдены чисто** (`Exit Code 0`, без ошибок парсинга, утечек сигналов и падений).

---

## Сборка под Nintendo Switch

Скрипт [`build_switch.ps1`](build_switch.ps1) автоматизирует экспорт и упаковку (при наличии настроенного экспорта/бинарников `lib/` и `smwr.nro`):

```powershell
powershell -ExecutionPolicy Bypass -File build_switch.ps1
```

Что делает сборщик:
1. Экспортирует `.pck` архивы (`minidayz.pck` и `game.pck`), исключая `tests/*`, `sources/*`, `dev_res/*` и служебные файлы (см. [`export_presets.cfg`](export_presets.cfg)).
2. Подготавливает каталог ресурсов `assets/` и `project.binary`.
3. Синхронизирует ARM64-модули (`minidayz.nro`, `smwr.nro`, `libgodot_android.so`, `libc++_shared.so`) и иконку в `builds/switch/minidayz/`.
4. Готовую папку `builds/switch/minidayz` достаточно скопировать на SD-карту в `sdmc:/switch/minidayz/`.

---

## Документация

* [`CODEX.md`](CODEX.md) — подробный технический кодекс, архитектура систем и журнал волн исправлений (включая Wave 21).
* [`AGENTS.md`](AGENTS.md) — правила разработки, строгая типизация GDScript 2.0, дисциплина минимальных правок и требования к проверкам.
