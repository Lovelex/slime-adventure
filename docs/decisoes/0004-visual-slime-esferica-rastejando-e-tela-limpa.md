---
status: vigente
data: 2026-12-01
area: visual
codigo: [tools/generate_art.lua, src/render/worldRenderer.ts:drawSlimeAndEyes, src/render/parallax.ts, src/render/uiRenderer.ts:drawHud]
---
# Slime quase esférica que rasteja, fundo em paralaxe e tela sem HUD

**Contexto:** o autor não gostou da barra de vida, do contador de finais, das moitas, das árvores e da toca. Pediu: "ela parece saltitar ao andar, enxergo que deveria ser ou rastejar ou rolar" e "falta animação de esticar ao pular, ao andar". Depois: "a slime não está legal, parece uma gelatina [...] ela é quase uma esfera". Também: "tem muito item no mapa, muito detalhe na terra, é pra não ter nada por hora". O fundo deveria ser "mais detalhado e paralaxado [...] montanhas e mato".
**Decisão:**
1. A slime é uma bola quase esférica de 16 px de largura na forma cheia, com a base levemente achatada, brilho oval no alto à esquerda e sombra embaixo à direita. A base não tem contorno escuro (com contorno, parecia flutuar). Cada estágio tem 6 poses geradas no Aseprite: parada, esticada, contraída, subindo, caindo e pousando.
2. Ela rasteja, sem quicar: alterna contraída, parada e esticada conforme a distância percorrida (`crawlDist`). Quando escorrega, fica na pose esticada.
3. A tela fica sem HUD durante o jogo: o tamanho da slime já mostra a gosma. Os finais aparecem no cartão do final e no Grimório (`[TAB]`).
4. O fundo tem quatro camadas de paralaxe desenhadas em código: montanhas nevadas, serra azulada, colinas e linha de mato.
5. O mapa fica vazio (`WORLD_PROPS` e `WORLD_SIGNS` vazios) e a terra é de cor lisa. O rastro de gosma é animado: ondulação, brilho que corre, bolhas e pingos.
**Alternativas:** rolar (o autor escolheu rastejar); deixar um contador discreto ou redesenhar o HUD (o autor escolheu tela limpa); afundar a slime 2 px na grama (descartada: os estágios pequenos entravam na terra).
**Consequências:** os objetos gerados no Aseprite (capim, pedra, toco, cogumelo, flores, placa) continuam no arquivo, mas não são usados. Eles voltam quando o nível for desenhado.
Relacionadas: [[0003-gosma-mesma-regra-no-ar-e-final-unico]]
