---
status: vigente
data: 2026-12-01
area: jogo
substitui: "[[0002-conservacao-gosma-e-dois-finais-mvp]]"
codigo: [src/sim/world.ts:step, src/sim/endings.ts:ENDINGS, src/sim/constants.ts:PHYS]
---
# Gosma segue a mesma regra no chão e no ar; por ora só existe o Final #1

**Contexto:** o autor disse que "a ideia de pular não deixar rastros não estava nos planos, no pulo deve manter os rastros". Depois, testando, achou dois problemas. Recolher só no pouso deixava buracos no rastro, o que impedia voltar a 100%. E pular para trás criava um atalho: "permite eu recoletar a slime atrás de mim me permitindo ir mais longe que o planejado". O autor pediu: "pular por cima da slime deveria recoletar a slime do chão".
**Decisão:**
1. A regra é a mesma no chão e no ar, aplicada quando o centro da slime muda de faixa (`STRIP_W = 8 px`). Entrar numa faixa com gosma recolhe 1 unidade. Entrar numa faixa seca deixa 1 unidade na faixa que ficou para trás. O pulo não solta gota extra no impulso.
2. Com isso o rastro nunca tem buracos e a invariante `mass + gosmaNoChao === MAX_MASS` continua valendo. A distância máxima é a que a massa alcança. A folga do último pixel (`LAST_PIXEL_MAX_DRY_DIST`) continua: com 1 pixel ela não solta gosma.
3. O Final #2 "Poupadora de Gosma" (pular economizava gosma até o marco) deixou de fazer sentido e foi **retirado por enquanto**, por escolha do autor ("tirar por enquanto"). O marco e `GOAL_X` saíram. `EndingId` hoje só tem `the_last_pixel`.
4. No chão a gelatina escorrega: `PHYS.decelGround` é baixo e `PHYS.turnGround` freia mais forte ao inverter a direção.
**Alternativas:** recolher só onde pousa (descartada: abria buracos e criava o atalho); não sujar de novo a faixa recém-limpa ao sair dela (descartada: também deixava buracos ao virar); mover o Final #2 para "voltar à toca" ou "sair pela esquerda" (oferecidas, o autor preferiu tirar).
**Consequências:** o autor aprovou o resultado ("agora é sem exploit e mais previsível"). Falta definir um novo segundo final.
Relacionadas: [[0002-conservacao-gosma-e-dois-finais-mvp]] [[0004-visual-slime-esferica-rastejando-e-tela-limpa]]
