# Registro de Uso de IA — Slime Adventure (Game Jam)

Este documento cumpre a exigência oficial da Game Jam (entrega até **08/12/2026**, tema **"The Last Pixel"**) de documentar integralmente tudo que foi produzido com auxílio de Inteligência Artificial.

---

## 1. Divisão de Autoria (Direção Humana vs. IA)

### Criado pelo Autor Humano (Direção Criativa & Game Design)
- Ideia central do jogo e nome (**Slime Adventure**).
- Mecânica principal: slime fofa que encolhe ao andar deixando gosma da própria cor no chão (chegando até 1 pixel) e que recupera a forma limpando a gosma ao voltar pelo caminho.
- Direção visual de humor: slime com **2 olhos que não encolhem** junto com o corpo, ficando com "zoião" desproporcional e engraçado até se desfazer.
- Estrutura macro inspirada em *Reventure*: múltiplos finais desbloqueáveis, absorção futura de itens e finais que abrem outros finais.
- Direção de ambientação: bioma estilo **Matagal** inspirado em *Reventure*.
- Desenho do primeiro nível e do Final #1: caminho reto para a direita para testar o encolhimento até disparar o final **"The Last Pixel"**.
- Escolha de engine/ecossistema: **Phaser 4.2.1** + pacote autoral `ase-live` (este pacote `ase-live` já existia previamente, de autoria do desenvolvedor).

### Gerado por IA (Agente Antigravity / Modelo Gemini 4 Carbon)
Todo o código-fonte inicial do projeto, scripts geradores de pixel art em Lua para Aseprite, fonte bitmap, síntese sonora WebAudio e redação técnica dos documentos foram gerados pelo agente de IA seguindo as especificações acima.

---

## 2. Inventário Completo de Artefatos Gerados por IA

### 2.1 Arte e Visual (Pixel Art Programática via Aseprite CLI)
Em vez de usar difusão de imagem raster (que gera pixels fora de grade e cores sujas), a IA escreveu o script Lua `tools/generate_art.lua` executado pelo `aseprite -b` para construir pixel a pixel arquivos `.aseprite` nativos e editáveis à mão:

1. **`art/slime.aseprite`**
   - 9 quadros/tags (`stage8` a `stage0`) representando o corpo gelatinoso rosa-amora reduzindo de `14x11` px até literalmente `1x1` px, com contorno escuro, sombra interna e brilho especular.
2. **`art/slime-eyes.aseprite`**
   - 5 tags (`normal`, `blink`, `wide`, `panic`, `happy`) para o par de olhos independentes que permanecem grandes enquanto o corpo encolhe.
3. **`art/matagal-tiles.aseprite`**
   - Peças `16x16` px do chão de grama, bordas laterais, subsolo de terra com pedregulhos e blocos de pedra musgosa no estilo blocado de *Reventure*.
4. **`art/matagal-props.aseprite`**
   - Elementos de ambientação do Matagal: árvore blocada de copa frondosa, moitas densas com frutinhas vermelhas, tufos de capim, flores campestres, placa de madeira, arco de pedra inicial (toca) e marco ancestral no fim da trilha.
5. **`src/render/pixelFont.ts`**
   - Fonte bitmap `5x7` px com alfabeto maiúsculo/minúsculo, números, pontuação e acentos do português (`ÁÀÂÃÉÊÍÓÔÕÚÇ`).

### 2.2 Código de Jogo e Simulação (`src/`)
- **`src/sim/constants.ts`, `src/sim/world.ts`, `src/sim/endings.ts`**: física 2D de passo fixo (`60 Hz`), *coyote time*, *jump buffer*, malha de gosma em faixas de `8 px` com conservação matemática (`massa + gosmaNoChao === MAX_MASS`) e detecção dos 2 finais do MVP (*"The Last Pixel"* e *"Poupadora de Gosma"*).
- **`src/sim/world.test.ts`**: testes automatizados em Vitest cobrindo perda de massa ao avançar, conservação e limpeza total da gosma ao voltar, economia de massa ao pular e disparo dos 2 finais.
- **`src/render/palette.ts`, `src/render/worldRenderer.ts`, `src/render/uiRenderer.ts`**: pintura do céu/colinas/nuvens em paralaxe, tiles, rastro úmido de gosma aderido à grama, deformação *squash & stretch*, partículas de gotas, HUD de massa/finais e cartões de final desbloqueado em moldura de madeira/pergaminho.
- **`src/app/main.ts`, `src/app/gameScene.ts`, `src/app/aseLoader.ts`, `src/app/storage.ts`**: cena Phaser 4.2.1, câmera suave com zoom dramático no último pixel, integração `watchSprites` com `ase-live` e salvamento local dos finais descobertos.

### 2.3 Áudio (`src/app/sfx.ts`)
- Efeitos sonoros retrô sintetizados em tempo real via Web Audio API (sem amostras externas): pulo gelatinoso, passo úmido deixando gosma, sucção ascendente ao limpar gosma, alerta cômico de 1 pixel, vinheta de final desbloqueado e clique de interface.

### 2.4 Documentação (`docs/` e `CLAUDE.md`)
- Estruturação de `docs/game-design.md`, `docs/identidade-visual.md`, `docs/decisoes/*` e deste relatório `docs/uso-de-ia.md`.

---

## 3. Histórico de Atualizações com IA

| Data | Etapa | O que a IA gerou/modificou | Revisão / Controle Humano |
|---|---|---|---|
| 2026-12-01 | Marco 1 (MVP) | Setup Phaser 4.2.1 + `ase-live`, gerador Lua de sprites `.aseprite` (slime 9 estágios + olhos + tiles/props Matagal), simulação de gosma/massa, 2 finais jogáveis, SFX WebAudio e testes Vitest | Pendente de playtest e ajustes finos pelo diretor |
| 2026-12-01 | Revisão visual e de mecânica (Claude Code / Claude Opus 5.5) | Slime refeita como bola quase esférica de 16 px, com 6 poses por estágio geradas em `tools/generate_art.lua` (rastejar, pular, cair, pousar); rastro de gosma animado; fundo em paralaxe com montanhas, colinas e mato (`src/render/parallax.ts`); remoção da barra de gosma e do contador de finais; mapa vazio e terra lisa; mesma regra de gosma no chão e no ar (`src/sim/world.ts`); remoção do Final #2; gelatina escorregadia; testes atualizados; Vite com `host` para teste na rede | Direção, referências e aprovação do autor a cada rodada (forma da slime, base sem sombra, correção do atalho de pular para trás) |
