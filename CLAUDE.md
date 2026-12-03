# Slime Adventure (Godot)

Jam "The Last Pixel", entrega até **08/12/2026**. Regras, controles e como editar fases: `README.md`.

## Decisões do autor
- Godot 4.7, recomeçado do zero (a versão Phaser/Reventure fica no primeiro commit do histórico). Branch oficial: `main`.
- Plataforma de precisão + puzzle de rastro em `480x270` (`30x17` tiles de `16 px`), câmera com *look-ahead* suave.
- Direção visual: bioma Matagal ensolarado + Slime Rosa-Amora esférica (9 estágios que rastejam até 1 pixel com "zoião"), sem espinhos por ora e sem barra de vida no HUD.
- 3 runs por fase; run acaba com massa zerada ou queda; rastro persiste entre runs (andar nele é grátis e mais rápido; pular de chão/parede que já tinha gosma quando ela chegou também é grátis, e o pulo na saída do portal sempre é); entre runs o último pixel volta voando ao início; depois da 3ª run a fase recomeça limpa na hora. HUD com 2 cronômetros (total da fase, zera com as 3 runs, e da run atual), que só andam com a slime viva e depois do primeiro comando da run; lupa do último pixel aparece já perto do fim da massa.
- Movimento, pulo assimétrico, wall slide e wall jump estilo Super Meat Boy (sem botão de agarrar).
- Sem dash. Andar por padrão e correr segurando botão, com aceleração (não arranca na hora), como no SMB.
- **Atravessar (Portal de Gosma):** a até 12 px de uma face com gosma, a slime ganha contorno de luz, a mira mostra um tracejado até a saída e o botão Atravessar (apertar ou segurar: segurando, entra sozinha no primeiro portal que aparecer) cruza o terreno em 8 direções (inclusive quinas). Sem gosma na face de saída o portal não existe: não brilha e não deixa atravessar (nunca mata). Grátis, sem limite; *coyote time* generoso na saída.
- Controle Nintendo (8BitDo) nativo: B = Pulo, Y/ZL/ZR = Correr, X/L/R = Atravessar, Select/R = Reiniciar a run (gasta a run), Start/Esc/P = Pausa (continuar, reiniciar a fase com as 3 runs, menu inicial), Start/A/B = Confirmar nas telas, D-Pad + analógico com 8 setores angulares limpos.
- Chegada com medalha pelo tempo da run (volta a ouro a cada run): ouro, prata, bronze e cobre (`tempo_ouro/prata/bronze` em `@export` na raiz de cada fase). A flâmula da bandeira mostra a medalha que ainda dá para pegar. Só passa de fase com bronze ou melhor; cobre recomeça a fase limpa.
- Chave (`cenas/chave.tscn`) + Blocos de Chave (pintados na camada `BlocosChave` de cada fase, tileset `arte/blocos_chave.tres`, que `fase.gd` converte em `cenas/bloco_chave.tscn`; desenho em `BlocoChave.PEDRA`): pegando a chave ela voa sozinha (ease in/out) até a fechadura do bloco mais perto e abre todos em cascata; run nova = chave volta e blocos trancam. Blocos trancados são sólidos, sem gosma e sem portal (`fase.trancada(celula)`).
- Pixel Perdido (`cenas/pixel_perdido.tscn`, um por fase): encostando ele segue a slime no ar estilo Celeste (+massa), só é coletado/salvo chegando à bandeira (voa para o slot da placa; sem ele, slot vazio); run perdida = ele voa de volta; save em `user://config.cfg` [pixels_perdidos], contagem na tela final.
- Conquistas dentro do jogo (`scripts/conquistas.gd`, aviso em `scripts/aviso_conquista.gd` numa CanvasLayer do Jogo, lista no menu com X/R): Primeiro Rastro, Ouro Puro, Perfeccionista, Na Primeira, Por um Pixel, Colecionador, Sem Gosma Grátis (run 2+ sem tocar rastro de runs anteriores, inclusive via portal), Quem Precisa de Chave? (vencer com blocos ainda trancados). "Vencer" = bronze ou melhor.
- Prioridade: fases fáceis de editar no editor do Godot (`Terreno` com 1 único tile + `Inicio` + `Bandeira`; o resto nasce de `fase.gd`).

## Código
- Nomes sempre por extenso, sem abreviação (variáveis, funções, parâmetros, constantes, chaves de dicionário, inclusive em `tools/`): `fase`, não `f`; `limite_esquerdo`, não `lim_esq`. Coordenadas `x`/`y` e `delta` do Godot são a exceção.
- `scripts/fase.gd` raiz de toda fase: cria rastro, efeitos, slime, câmera com *look-ahead* e enquadramentos (`ReferenceRect` filhos da fase = zonas de câmera; sair de todas pelos lados/baixo é queda; sem nenhuma, zona automática em volta do terreno, centralizada se estreita), fundo e HUD; sem parede invisível; raycast DDA de Portal de Gosma (`buscar_portal`) e ciclo das 3 runs.
- `scripts/slime.gd` física SMB (andar/correr) + Atravessar o Portal de Gosma, pintura do rastro, massa e animação de 9 estágios. Números em `@export`; `ritmo` é o relógio da física dela (0.8 = 20% mais lenta, mesmo pulo).
- `scripts/terreno.gd` (`@tool`) autotile visual da grama/terra para o tile único `solido`.
- `scripts/rastro.gd` faces pintadas (`Vector3i(x, y, lado)`) e desenho da gosma.
- `scripts/fundo.gd`, `scripts/efeitos.gd`, `scripts/paleta.gd`, `scripts/fonte_pixel.gd` paralaxe `480x270`, túnel luminoso/preview do portal e partículas chapadas, paleta oficial e fonte bitmap `5x7`.
- `scripts/jogo.gd` autoload: controles teclado + 8BitDo Nintendo, vibração e lista de fases (`res://fases/*.tscn`).
- Idioma: inglês é o padrão (jam), português opcional (Tab/Select na tela inicial, ou na pausa; salvo em `user://config.cfg`). Textos são escritos em PT no código/cenas e passam por `tr()`; a tradução EN fica em `scripts/idioma.gd` (texto novo = acrescentar lá).
- Tileset único (`solido`, camada física 1); slime na camada 3 (máscara 1).
- Autoloads não existem em scripts `-s`; use `get_node("/root/Jogo")`, não o nome global.
- Depois de mexer em mecânica: `godot --headless --path . -s tools/teste.gd` tem que dar TUDO OK.
- MCP `godot` (godot-mcp-runtime) está instalado: dá para rodar o jogo, tirar print e simular input.
