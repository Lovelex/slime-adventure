# Identidade Visual — Slime Adventure

Documento de referência visual do projeto (prevalece e complementa as regras gerais de revisão visual).

## 1. Direção de Arte e Escala
- **Resolução lógica:** `320 x 180` pixels (16:9 nativo; escala inteira 4x em 720p, 6x em 1080p, 8x em 1440p).
- **Filtro:** `Nearest` obrigatório em todo lugar (`pixelArt: true`, `roundPixels: true`, `antialias: false`, CSS `image-rendering: pixelated`).
- **Grade base:** tiles de `16 x 16` px inspirados nos blocos geométricos limpos e vegetação densa de *Reventure* (bioma Matagal).
- **Luz:** vinda do topo-esquerda (sol da manhã no matagal).

## 2. Paleta Oficial (Tokens)

Nenhuma cor fora da paleta do mundo/interface deve aparecer na tela.

### Slime (Gelatina Rosa-Amora & Olhos)
- `SLIME_OUTLINE`: `#4a182c` (contorno ameixa escuro)
- `SLIME_SHADOW`: `#b33660` (base translúcida)
- `SLIME_MID`: `#e85d88` (corpo principal e gosma fresca)
- `SLIME_LIGHT`: `#ff94b4` (volume superior)
- `SLIME_SPECULAR`: `#ffd6e2` (brilho úmido de gelatina)
- `EYE_WHITE`: `#fffdf5` (esclera quente)
- `EYE_OUTLINE`: `#241722` (contorno dos olhos e pupila)

### Bioma Matagal (Céu, Vegetação e Terra)
- `MOUNT_FAR`: `#a9c8de` / `MOUNT_FAR_SHADE`: `#8eb0cb` (montanhas distantes)
- `MOUNT_MID`: `#7ba3bf` / `MOUNT_MID_SHADE`: `#658ca9` (serra azulada)
- `SNOW`: `#f4f9fc` / `SNOW_SHADE`: `#d3e4ef` (neve dos picos)
- `SKY_TOP`: `#7ec8eb`
- `SKY_HORIZON`: `#bce6f7`
- `CLOUD_LIGHT`: `#fffdf5` / `CLOUD_SHADOW`: `#cde3ed`
- `HILL_FAR`: `#4f876d` / `HILL_NEAR`: `#396b54`
- `BUSH_OUTLINE`: `#193829` / `BUSH_DARK`: `#26593e` / `BUSH_MID`: `#3e8746` / `BUSH_LIGHT`: `#6ec952`
- `BERRY_RED`: `#d94e5a` / `BERRY_LIGHT`: `#ff9691`
- `GRASS_TOP`: `#86de59` / `GRASS_MID`: `#52b04b` / `GRASS_DARK`: `#2f7038`
- `DIRT_LIGHT`: `#a86b47` / `DIRT_MID`: `#8a5236` / `DIRT_DARK`: `#633926` / `DIRT_DEEP`: `#45261a`
- `WOOD_LIGHT`: `#ba7d49` / `WOOD_MID`: `#8f5932` / `WOOD_DARK`: `#59341d`
- `STONE_LIGHT`: `#b5bdb3` / `STONE_MID`: `#838f84` / `STONE_DARK`: `#505c54`
- `GOLD_SHRINE`: `#f2c641` / `GOLD_DARK`: `#b57f22`

### Molduras e Interface (Madeira & Pergaminho Pixelado)
- `UI_WOOD_OUTER`: `#382012`
- `UI_WOOD_MID`: `#734425`
- `UI_WOOD_INNER`: `#a6693d`
- `UI_PAPER_BG`: `#f2e5c4`
- `UI_PAPER_SHADOW`: `#d9c498`
- `UI_INK_DARK`: `#2b1b12`
- `UI_INK_MUTED`: `#6e4e37`

## 3. Tipografia e Molduras
- **Fonte:** fonte bitmap `5x7` em pixel art desenhada sob medida em `src/render/pixelFont.ts` (com acentuação PT-BR completa), renderizada direto no canvas sem suavização. Nenhuma fonte web/sistema aparece ao jogador.
- **Molduras:** placas de madeira com cantos chanfrados de `1-2 px` em pixel art e miolo de pergaminho (`UI_PAPER_BG`), integradas ao mundo do Matagal. Zero `border-radius` CSS, zero sombra difusa, zero emojis.

## 4. Origem dos Assets

Todos os assets desta versão foram gerados por código/scripts com assistência de IA e verificados contra a paleta oficial e grade de pixels:

| Asset / Arquivo | Tipo | Origem / Ferramenta | Retrabalho / Validação |
|---|---|---|---|
| `art/slime/slime.aseprite` | Sprite (9 estágios, bola de 16x14 até 1x1 px, 6 poses cada) | Gerado via script Lua (`tools/generate_art.lua`) no `aseprite -b`; criado por IA (Gemini) e refeito por IA (Claude) a partir de referências do autor | Forma quase esférica, base sem contorno, poses de rastejar/pular/cair/pousar, `@pe` e `@olhos` por quadro |
| `art/slime-eyes.aseprite` | Sprite (poses `normal`, `blink`, `wide`, `panic`, `happy`) | Gerado via script Lua (`tools/generate_art.lua`) no `aseprite -b`, criado por IA (Gemini) | Sem cores fora de `EYE_*`, proporção cômica constante sobre todos os estágios do corpo |
| `src/render/parallax.ts` | Fundo em paralaxe (montanhas nevadas, serra, colinas, mato, nuvens) | Desenhado em código por IA (Claude) | 4 camadas que se repetem a cada 480 px, paleta `MOUNT_*`/`SNOW*`/`HILL_*` |
| `art/matagal-tiles.aseprite` | Tileset `16x16` (grama, bordas, terra, pedra) | Gerado via script Lua (`tools/generate_art.lua`) no `aseprite -b`, criado por IA (Gemini) | Paleta restrita ao Matagal, encaixe contínuo horizontal e vertical conferido |
| `art/matagal-props.aseprite` | Props de cenário (capim, pedras, toco, cogumelo, flores, placa); fora do mapa por enquanto | Gerado via script Lua (`tools/generate_art.lua`) no `aseprite -b`; criado por IA (Gemini) e refeito por IA (Claude) | Silhueta limpa sem pixels órfãos, paleta unificada do bioma Matagal |
| `src/render/pixelFont.ts` | Fonte bitmap `5x7` PT-BR | Matrizes de pixels codificadas por IA (Gemini) | Leitura nítida em escala inteira 1x/2x sobre pergaminho e madeira |
| `src/app/sfx.ts` | Efeitos sonoros 8-bit / chiptune | Síntese procedural via Web Audio API escrita por IA (Gemini) | Volumes normalizados, respostas curtas para pulo, gosma, reabsorção, UI e finais |
