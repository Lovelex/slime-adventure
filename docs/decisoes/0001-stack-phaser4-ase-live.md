---
status: vigente
data: 2026-12-01
area: arquitetura
codigo: [package.json, vite.config.ts, src/sim/world.ts, src/app/main.ts]
---
# Phaser 4.2.1 + TypeScript + Vite + ase-live com simulação pura isolada

**Contexto:** o autor pediu inicialmente Godot com MCP e em seguida decidiu usar Phaser na última versão ("vamo de phazer mesmo / ultima versão") para a Game Jam com prazo em 08/12/2026.
**Decisão:** adotar `phaser@4.2.1` com TypeScript estrito, Vite, Vitest e o plugin local `ase-live` (`github:Lovelex/ase-live#v0.4.0`), separando `src/sim` (lógica pura sem DOM/Phaser), `src/render` (canvas lógico `320x180` em pixel art nearest-neighbor) e `src/app` (integração Phaser, áudio procedural WebAudio e `watchSprites`).
**Alternativas:** Godot 4 + MCP (descartada pelo autor em favor do fluxo Phaser já maduro na máquina); Canvas 2D sem Phaser (descartada para atender ao pedido explícito por Phaser 4.2.1).
**Consequências:** edição de sprites em `.aseprite` reflete ao vivo sem recarregar a página; build estático leve para publicação Web no itch.io; `src/sim` permanece 100% testável em Vitest sem navegador.
Relacionadas: [[0002-conservacao-gosma-e-dois-finais-mvp]]
