# Slime Adventure

[![Verificar](https://github.com/Lovelex/slime-adventure/actions/workflows/verificar.yml/badge.svg)](https://github.com/Lovelex/slime-adventure/actions/workflows/verificar.yml)

A precision platformer / trail puzzle made in **Godot 4.7** for the game jam
**"The Last Pixel"** (December 2026) by Lovelex Ideas.

A slime leaves goo on every surface it touches and shrinks stage by stage until a single
pixel is left, balancing two huge eyes. Each level gives you **3 runs**: the goo stays on
the map for the next attempt, running on it is free (and faster), and any wall with goo
on **both** sides becomes a **Goo Portal** you can pass through in 8 directions.

**This project is finished and will not be continued by its authors.** The code and art
are open so anyone can keep the game going, fork it, or take pieces of it for something
else. See [License](#license).

- Player guide, rules, controls and level editing walkthrough (Portuguese): [`docs/GUIA.md`](docs/GUIA.md)
- Code: MIT ([`LICENSE`](LICENSE)) · Art: CC BY 4.0 ([`LICENSE-ART.md`](LICENSE-ART.md)) · Studio logo: not licensed

---

## Quick start

Requirements: **Godot 4.7.2** (standard build, GDScript only — no C#, no plugins, no
GDExtension). Renderer: GL Compatibility (runs on the web and on old GPUs).

```sh
git clone https://github.com/Lovelex/slime-adventure.git
cd slime-adventure
godot --path .                      # play (opening logo -> main menu)
godot --path . fases/01_rastro.tscn # play one level directly (skips menus)
godot -e --path .                   # open the editor
```

In the editor, open any scene in `fases/` and press **F6** to test that level.

### Tests and lint

```sh
tools/verificar.sh                                  # everything below, same as CI
godot --headless --path . -s tools/teste.gd         # test suite only
```

`tools/verificar.sh` runs `gdlint` and `gdformat --check` ([gdtoolkit](https://github.com/Scony/godot-gdscript-toolkit)
4.5, `pip install "gdtoolkit==4.5.0"`; config in `gdlintrc`, default 100-column format), imports the
project, loads every script and scene with `-d`
(`tools/carregar_scripts.gd`) and fails on any GDScript warning or on a collision node with no
shape (the editor's yellow triangle), then runs the test suite. The GitHub Action
(`.github/workflows/verificar.yml`) runs it on every push and pull request with Godot 4.7.2.
Integer division is intentional everywhere, so that one warning is turned off in
`project.godot`; every other default warning counts.

A headless suite (~165 checks) that loads real levels and drives the slime with simulated
input: movement, wall jumps, trail painting and mass, portal raycasts, the 3-run cycle,
medals, keys, false walls, camera zones, achievements and save data. It writes to a
separate config file, never to the player's save. It ends with `TUDO OK` or `N FALHA(S)` (exit code = number of failures).

### Web build (itch.io)

Needs the Godot 4.7.2 export templates.

```sh
godot --headless --path . --export-release "Web" build/web/index.html
cd build/web && zip -r ../slime-adventure-web.zip .
```

Single-threaded build (no SharedArrayBuffer needed). On itch.io: HTML project, 960x540
embed, fullscreen button on.

---

## A note on language

The game ships in **English** by default with optional Brazilian Portuguese, but **all
identifiers, comments and in-code strings are in Portuguese**. Strings are written in
Portuguese and passed through `tr()`; the English table lives in `scripts/idioma.gd`
(add a line there for every new string).

Names are always spelled out (no abbreviations), so a translator handles most of it. A
short glossary of the domain words you will see everywhere:

| Portuguese | Meaning |
|---|---|
| `fase` | level |
| `slime`, `massa` | the player, its mass (shrinks as it is spent) |
| `rastro`, `gosma`, `face` | trail, goo, a painted side of a tile |
| `atravessar`, `portal` | the "pass through" action / Goo Portal |
| `run`, `vida` | one attempt (3 per level), life |
| `terreno`, `tile`, `celula` | terrain, tile, grid cell |
| `enquadramento` | camera zone (a `ReferenceRect`) |
| `apresentação` | camera intro flyover to the flag |
| `olhar` | "look around the map" camera action |
| `bandeira`, `chegada` | goal flag, arrival |
| `medalha` (`PIXEL_PERFEITO`, `ouro`, `prata`, `FECHADO`) | finish rank, shown in game as passages: prismatic (with the Prismatic Pixel), golden, open (normal clear); `FECHADO` = "passage closed", too slow: not a medal, the level restarts |
| `chave`, `bloco_chave`, `trancada` | key, key block, locked |
| `parede_falsa`, `revelar` | false wall (secret passage), reveal |
| `pixel_perdido` | the "Prismatic Pixel" collectible |
| `conquista` | achievement |
| `pulo`, `correr`, `andar`, `parede` | jump, run, walk, wall |
| `esquerda`/`direita`/`cima`/`baixo` | left/right/up/down |
| `tempo`, `limite`, `posicao`, `direcao` | time, limit, position, direction |

---

## Project layout

```
arte/        PNG art, tileset resources (CC BY 4.0, except the studio logo)
cenas/       reusable scenes: opening, menu/end screen, flag, key, key block,
             golden pixel, tutorial signs (cenas/placas/)
fases/       the levels, loaded automatically in file-name order (01_, 02_, ...)
scripts/     all game code (one class per file, `class_name` = PascalCase of the file)
tools/       headless scripts: test suite, test level, legacy generators
docs/        player / level-editing guide (Portuguese)
```

There is **one autoload**, `Jogo` (`scripts/jogo.gd`). Almost everything else is created
by code from the level root, so a level scene stays tiny and easy to edit by hand.

## Architecture

### Level root: `Fase` (`scripts/fase.gd`)

Every level scene is a `Node2D` with `fase.gd` and just a few children:

| Node | Type | Purpose |
|---|---|---|
| `Terreno` | `TileMapLayer` + `terreno.gd` | solid ground, a single tile (`solido`) |
| `Inicio` | `Marker2D` | spawn point |
| `Bandeira` | instance of `cenas/bandeira.tscn` | goal; drawn in game as a floor drain with a lamp post (`scripts/ralo.gd`), `visual_ralo = false` brings back the original flag |
| `BlocosChave` | `TileMapLayer` (optional tiles) | converted to key blocks at runtime |
| `ParedeFalsa` | `TileMapLayer` + `parede_falsa.gd` (optional tiles) | secret passages |
| any `ReferenceRect` | | camera zones (optional) |
| `Chave`, `PixelPerdido`, signs | scene instances (optional) | key, collectible, tutorials |

Exported on the root: `nome_fase`, `tempo_ouro`, `tempo_prata`, `bonus_pixel` (medal
times, in seconds of the current run).

In `_ready()` the level creates the trail (`Rastro`), effects (`Efeitos`), camera
(`CameraFase`), HUD (`Hud`), background (`Fundo`), the portal raycaster (`PortalGosma`),
key blocks and false-wall sections, then spawns the slime. `Fase` owns the **3-run cycle**
(death -> last pixel flies back to the start -> new slime; after run 3 the level resets
clean), the two timers, medals, arrival, achievements checked on arrival, key/lock logic
and false-wall reveal. It is also the **facade** other nodes query: `buscar_portal`,
`fora_da_fase` (fell out of every camera zone), `trancada` (cell holds a locked block),
`escondida` (cell hidden behind a closed false wall), `vazio`, `em_apresentacao`.

### Main scripts

| Script | Class | What it does |
|---|---|---|
| `scripts/slime.gd` | `Slime` (`CharacterBody2D`) | Super Meat Boy–style movement: walk by default, hold Run to accelerate, asymmetric jump, wall slide / wall jump, coyote and buffers. Goo Portal traversal, trail painting, mass spending (`custo_face`, `custo_pulo`) and the 9 shrinking sprite stages. Every tuning number is an `@export`; `ritmo` scales the slime's own clock. |
| `scripts/rastro.gd` | `Rastro` | Painted faces as a dictionary `Vector3i(cell_x, cell_y, side) -> time painted` (side = `CIMA/DIREITA/BAIXO/ESQUERDA`) and the goo drawing with drips. |
| `scripts/portal_gosma.gd` | `PortalGosma` | Grid DDA raycast through solid tiles in 8 directions. A portal exists only if both entry and exit faces have goo, nothing locked is in the way and the slime's box fits at the exit. Casts 5 parallel rays so a slime standing on 1 px of a ledge still finds it. |
| `scripts/camera_fase.gd` | `CameraFase` (`Camera2D`) | Camera zones (`ReferenceRect`s; automatic zone around the terrain if none), smooth zone transitions, look-ahead, run zoom, screen shake, "look around the map" and the intro flyover to the flag (skippable with Jump only). |
| `scripts/terreno.gd` | `Terreno` (`@tool`) | Visual autotile for the single tile: stone slabs, edges, cracks, inner corners. Runs in the editor too. Sibling `Terreno` layers count as neighbours. |
| `scripts/parede_falsa.gd` | `ParedeFalsa` (extends `Terreno`) | Looks like terrain, no collision. Glowing cracks and dust hint at it; entering reveals a cave background. The level splits the layer into connected sections. |
| `scripts/chave.gd`, `bloco_chave.gd` | `Chave`, `BlocoChave` | Key flies to the nearest lock and opens every block in a cascade; a new run re-locks them. |
| `scripts/pixel_perdido.gd` | `PixelPerdido` | Prismatic Pixel: follows the slime Celeste-style, only collected on arrival within gold + bonus time, leaves the level if time runs out. |
| `scripts/hud.gd` | `Hud` (`CanvasLayer`) | Timers, lives, medal target, pause menu, result panel, magnifier for the last pixel. |
| `scripts/efeitos.gd`, `fundo.gd` | `Efeitos`, `Fundo` | Flat pixel particles, portal tunnel and preview line; parallax "Alchemist Lab" background with animated sprites. |
| `scripts/jogo.gd` | autoload `Jogo` | Input map (keyboard + any pad by button position, remappable), device and pad-family detection for button prompts (Xbox default, Nintendo/8BitDo, PlayStation), rumble, level list (`res://fases/*.tscn`), options, save file, medals/times/achievements, web scaling, debug mode (dev builds only). |
| `scripts/tela.gd`, `painel_*.gd` | | Main/end screen, level select, options/controls, achievements, debug panels. |
| `scripts/estilo_interface.gd`, `fonte_pixel.gd`, `paleta.gd`, `som_interface.gd` | | Shared UI kit, 5x7 bitmap font (with PT-BR accents), official palette, UI sounds synthesized in memory (no audio files). |
| `scripts/slime_real.gd` | `SlimeReal` (static) | Reward for every achievement ("Golden Slime" in game): golden crown, body and trail. Pink slime/trail colors pass through `SlimeReal.cor()` and the sprite through `SlimeReal.textura()`; on/off in the achievements panel (`Jogo.definir_slime_real`). |
| `scripts/agradecimentos.gd` | `cenas/agradecimentos.tscn` | Thank-you screen with pixel fireworks, shown once on the next scene change after the last achievement (`Jogo.abrir_agradecimentos_pendentes`) and from the achievements panel. |
| `scripts/som_jogo.gd` | `SomJogo` (child of `Jogo`) | Gameplay sound effects from `arte/sons/*.wav`: jump, portal, key, lock, Prismatic Pixel, finish jingles per medal. `SomJogo.tocar(node, name)` plays flat; `SomJogo.tocar_em(node, name, owner)` hangs an `AudioStreamPlayer2D` on a node (stereo by screen side, follows it). |
| `scripts/idioma.gd` | | PT -> EN translation table. |

### Rendering and physics conventions

- Internal resolution **480x270**, 16 px tiles (30 x ~17 tiles per screen), nearest
  filtering everywhere, window 1440x810 by default.
- Terrain: one tileset (`arte/tileset.tres`), one tile, physics layer 1. Slime on layer 3
  (mask 1).
- Most visuals are drawn with `draw_rect` in code rather than sprites, so they always match
  the palette in `scripts/paleta.gd`.
- Button prompts never hard-code a key: use `EstiloInterface.rotulo_dica(item, action)`,
  which shows the binding of the device used last (keyboard or gamepad).

### Save data

`user://config.cfg` (`ConfigFile`). Sections: `[jogo]` (language, volume, fullscreen,
`versao_medalhas` for the medal-format migration), `[controles_teclado]`,
`[controles_controle]` (remapped bindings), `[medalhas]` (best medal per level), `[tempos]` (best run time with and without the Prismatic Pixel),
`[pixels_perdidos]`, `[conquistas]`, `[extras]` (Golden Slime on/off, thank-you screen pending), `[debug]`. Per-level keys use the level's file path,
so **renaming a level file loses its saved progress**.

---

## Making levels

Short version (full walkthrough in [`docs/GUIA.md`](docs/GUIA.md)):

1. Duplicate a scene in `fases/` and give it the next number prefix (`05_my_level.tscn`).
   Order in the game = file-name order; the displayed number comes from that position.
2. Paint `Terreno` with the single tile, place `Inicio` and `Bandeira`.
3. Optional: paint `BlocosChave` and drop a `cenas/chave.tscn`; paint `ParedeFalsa` over a
   secret area; drop one `cenas/pixel_perdido.tscn`; add `ReferenceRect`s for camera zones.
4. Set `nome_fase` (and its English line in `scripts/idioma.gd`) and the medal times on the
   root.
5. **F6** to play it, then run the test suite.

## Tools

| Command | |
|---|---|
| `tools/verificar.sh` | lint + format check + warnings + scene check + test suite (what CI runs) |
| `gdformat scripts tools` | formats every script (needs gdtoolkit) |
| `godot --headless --path . -s tools/teste.gd` | test suite |
| `godot --headless --path . -s tools/medir_pulo_portal.gd` | prints post-portal jump heights (tuning aid) |
| `godot --headless --path . -s tools/gerar_arte.gd` | **legacy**: regenerates the original slime/eyes/tile/key-block PNGs. Overwrites the current art. |
| `godot --headless --path . -s tools/gerar_sons.gd` | regenerates the synthesized sound effects in `arte/sons/` (then run `godot --headless --path . --import`). |
| `python3 tools/medir_sons.py` | perceived loudness of each sound in game (EBU R128 max momentary via ffmpeg + `SomJogo.VOLUME_DB`); tiers: highlight -16, medium -19, frequent -24, fireworks -26 LUFS. |
| `godot --headless --path . -s tools/gerar_placas.gd` | regenerates the 60x47 pixel-art tutorial signs in `arte/placas/` (shown at scale 1; then run `godot --headless --path . --import`). |
| `tools/gravar_gifs.sh [chave passagem pixel rastro atravessar]` | records gameplay GIFs into `build/gifs/` (scripted runs in `tools/gravar_gif.gd`, Godot Movie Maker at a fixed 30 fps, assembled at 480x270 by `tools/montar_gif.py` with Pillow; `ESCALA=2` for 960x540). Needs a window, not headless. |
| `godot --headless --path . -s tools/gerar_fases.gd` | **legacy**: builds the tileset and the 4 original levels when their scenes are missing (`-- --recriar` overwrites them with the old layouts). |

## Ideas that were left on the table

Things discussed but never built, in case you want to pick them up: an enemy that cleans
goo ("sponge beetle"), dry stone/sand that absorbs goo, a full-level time record
(from the first life), more levels and biomes.

---

## License

- **Code** (scripts, scenes, resources, configuration, tools): [MIT](LICENSE).
- **Art** (images in `arte/`): [CC BY 4.0](LICENSE-ART.md) — credit
  "Slime Adventure by Lucas Humberto / Lovelex Ideas".
- **Exception:** `arte/lovelex_ideas.png`, the Lovelex Ideas studio logo, is **not**
  licensed for reuse. Replace it if you publish a derivative (see `LICENSE-ART.md`).

Made with [Godot Engine](https://godotengine.org) (MIT).
