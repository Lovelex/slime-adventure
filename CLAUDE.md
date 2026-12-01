# CLAUDE.md - Slime Adventure

Jogo de plataforma 2D em pixel art criado para Game Jam (prazo: 08/12/2026, tema **"The Last Pixel"**).
Inspirado na estrutura de múltiplos finais de *Reventure*: o jogador controla uma slime fofa que deixa rastro de gosma ao andar pelo chão seco, encolhendo até sobrar literalmente 1 pixel (com os dois olhos grandes intactos), e pode voltar pelo próprio rastro para limpar o chão e recuperar a forma.

Decisões do projeto: `docs/decisoes/indice.md` (ler o índice da área antes de mexer nela).
Design macro e escopo atual: `docs/game-design.md`.
Identidade visual e origem dos assets: `docs/identidade-visual.md`.
Registro obrigatório de uso de IA (regra da Game Jam): `docs/uso-de-ia.md`.

## Stack
- TypeScript (`strict`), Vite, **Phaser 4.2.1** (render, janela, input), Vitest.
- Pixel art em `.aseprite` na pasta `art/` lida ao vivo via `ase-live` (`http://localhost:5174/__ase-live/` no modo dev).
- Áudio procedural retrô via Web Audio API (`src/app/sfx.ts`, zero dependência externa).

## Arquitetura em Camadas
1. `src/sim/`: simulação pura e determinística (`step(world, input)` em `DT = 1/60`). Nunca importa Phaser, DOM ou `window`. Mantém invariante matemática `slime.mass + gosmaNoChao === MAX_MASS`.
2. `src/render/`: leitura do estado da simulação, pintura pixel-a-pixel em canvas/texturas do Phaser (`320x180` lógico, escala inteira/nearest), fonte bitmap própria (`pixelFont.ts`), sem importar `ase-live` diretamente.
3. `src/app/`: bootstrap do Phaser 4, ponte com `ase-live/sprites` (`watchSprites`), leitura de teclado, persistência dos finais desbloqueados (`localStorage`) e síntese sonora.

## Comandos
- `npm run dev` — servidor Vite em `http://localhost:5174` (galeria de sprites em `/__ase-live/`).
- `npm run art` — regera os arquivos `.aseprite` base em `art/` via `aseprite -b --script tools/generate_art.lua`.
- `npm test` — roda a suíte Vitest (`rtk proxy ./node_modules/.bin/vitest run`).
- `npm run typecheck` — valida `tsconfig.json` e `tsconfig.sim.json` (garante isolamento da `sim`).
- `npm run build` — checagem de tipos + build estático de produção em `dist/` pronto para itch.io.

## Regra da Game Jam (Uso de IA)
Toda arte, código, texto ou efeito sonoro gerado ou alterado com auxílio de IA **deve** ser atualizado imediatamente em `docs/uso-de-ia.md` e na tabela "Origem dos assets" em `docs/identidade-visual.md`.
