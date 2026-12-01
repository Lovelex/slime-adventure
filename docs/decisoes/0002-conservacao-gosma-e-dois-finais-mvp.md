---
status: substituida
substituida_por: "[[0003-gosma-mesma-regra-no-ar-e-final-unico]]"
data: 2026-12-01
area: jogo
codigo: [src/sim/constants.ts, src/sim/world.ts, src/sim/endings.ts]
---
# Conservação exata de massa/gosma, olhos fixos e 2 finais na reta do Matagal

**Contexto:** o autor definiu que a slime se desfaz ao andar deixando gosma da sua cor no chão, retoma a forma e limpa o chão ao voltar pelo rastro, mantém os 2 olhos do mesmo tamanho ("zoião" cômico) até sobrar 1 pixel, e pediu focar primeiro em feel, sprites, arte do bioma Matagal e 2 finais (sendo o 1º "The last pixel" num cenário reto para a direita).
**Decisão:**
1. O chão é dividido em faixas de `8 px` (`STRIP_W`). Sair de uma faixa seca deixa 1 unidade de gosma e reduz `mass` em 1; pisar numa faixa já com gosma tendo `mass < MAX_MASS` limpa a faixa e soma 1 em `mass`, mantendo a invariante `slime.mass + gosmaNoChao === MAX_MASS`.
2. Em `mass === 1`, a slime vira literalmente 1 pixel com os dois olhos grandes intactos por uma curta margem de passos antes de soltar a última gota (`mass = 0`) e disparar o Final #1 (`the_last_pixel`: "The Last Pixel").
3. Como o pulo não arrasta no chão durante o voo, pular economiza massa e permite alcançar o marco de pedra no fim da reta à direita, disparando o Final #2 (`poupadora_de_gosma`: "Poupadora de Gosma"). Slime rosa-amora (`#e85d88`) escolhida para contraste alto contra a grama verde e o céu azul do Matagal.
**Alternativas:** perda contínua por tempo (descartada pois quebraria a limpeza exata do chão ao voltar); 2º final indo para a esquerda (deixado como expansão futura para manter o teste todo na reta à direita).
**Consequências:** mecânica emergente imediata já no corredor reto (andar reto = Final #1; ir pulando = Final #2; voltar = limpa tudo e recupera 100% da forma).
Relacionadas: [[0001-stack-phaser4-ase-live]]
