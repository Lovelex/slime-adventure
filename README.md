# Slime Adventure

Jogo de plataforma de precisão e quebra-cabeça de rastro para a game jam **"The Last Pixel"** (entrega até 08/12/2026), feito em **Godot 4.7** (`480x270`, tiles de `16 px`).

A slime deixa rastro por onde encosta e encolhe estágio por estágio até sobrar **um único pixel** equilibrando dois olhões. Cada fase tem **3 runs**: o rastro fica no mapa para a tentativa seguinte, e correr sobre ele é de graça (e mais rápido). O movimento segue o Super Meat Boy: a slime anda por padrão, corre segurando **Correr** e acelera até a velocidade em vez de arrancar na hora. **Atravessar (Portal de Gosma):** quando a slime está a até 12 px de uma face pintada com gosma e há gosma também do outro lado, ela ganha um contorno de luz, a mira mostra um tracejado até a saída e o botão **Atravessar** leva ela através da parede, chão ou quina, em qualquer uma das **8 direções**. Sem gosma do outro lado, nada acontece. Atravessar não gasta massa e a saída dá um *coyote time* generoso para emendar um pulo no ar.

## Controles

| Ação | Teclado | Controle Nintendo (8BitDo) |
|---|---|---|
| Andar / mirar o Atravessar (8 direções) | Setas / WASD | D-Pad ou Analógico Esquerdo |
| Pular (soltar cedo = pulo curto) | C / Z / Espaço / K | **B** (baixo) |
| Correr (segurar) | Shift / J | **Y** (esquerda), **ZL** ou **ZR** |
| Atravessar a gosma | X / L | **X** (cima), **L** ou **R** |
| Confirmar nas telas | Enter / Espaço / C / Z | **Start (`+`)**, **A** (direita) ou **B** (baixo) |
| Reiniciar a run (gasta a run, como morrer) | R | **Select (`-`)** |
| Pausa (continuar / reiniciar a fase com as 3 runs / menu inicial) | Esc ou P | **Start (`+`)** |
| Tela cheia | F11 | — |

**Na parede (estilo Super Meat Boy):** basta segurar na direção da parede no ar para deslizar devagar pintando a superfície; aperte **Pulo** para chutar para o outro lado (sem botão de agarrar).

## Regras

- Uma run termina quando a massa da slime acaba (ela se desfaz no último pixel), ao cair num abismo ou ao tentar atravessar sem gosma do outro lado.
- Depois de 3 runs sem alcançar a bandeira, a fase recomeça limpa (sem rastro).
- **Atravessar:** a slime brilha quando está a até 12 px de uma face com gosma na direção mirada (ou para onde olha) e a face de saída também tem gosma; um tracejado mostra onde ela vai sair. Dá para apertar ou segurar o botão: segurando, ela entra sozinha no primeiro portal que aparecer na mira. Atravessa na horizontal, vertical ou diagonal na quina. A saída dá *coyote time* generoso.
- Gastam massa: pintar uma face seca nova e pular. Atravessar é de graça. Todos os ajustes de física e massa ficam em `@export` no `scripts/slime.gd` para calibrar direto no Inspector.

## Idioma

O jogo abre em **inglês** (padrão da jam). Para jogar em português: **Tab** ou **Select** na tela inicial, ou a opção de idioma no menu de pausa. A escolha fica salva. Textos novos são escritos em português com `tr("...")` e a versão em inglês vai em `scripts/idioma.gd`.

## Medalhas

Cada fase tem 3 tempos no nó raiz (Inspector > **Medalhas**): `Tempo Ouro`, `Tempo Prata` e `Tempo Bronze`, em segundos, contados no cronômetro da run (cada run nova volta a valer ouro); o menu de pausa mostra os 3 tempos. Acima do bronze é **cobre**: a slime chega, mas a fase recomeça; só passa de fase com bronze ou melhor. A flâmula da bandeira muda de cor conforme a medalha que ainda dá para pegar. Na placa de conclusão, **TENTAR DE NOVO** faz o mesmo que o Select (gasta a run e volta com a vida que sobrar, rastro mantido; na última vida a fase recomeça limpa) e **REPETIR FASE** recomeça a fase com as 3 runs.

## Como editar e criar fases

As fases ficam em `fases/` e são carregadas automaticamente em ordem alfabética (`01_...`, `02_...`).

1. Abra o projeto no Godot e abra qualquer cena em `fases/` (por exemplo `fases/03_portal.tscn`).
2. Selecione o nó **Terreno** e, no painel **TileMap**, pinte o **único tile** (`solido`) com o botão esquerdo e apague com o botão direito (`@tool` desenha grama, bordas e cantos ao vivo).
3. Posicione o **Inicio** (onde a slime nasce) e a **Bandeira** (chegada).
4. Aperte **F6** para testar a fase aberta.

### Conquistas
8 conquistas dentro do jogo (lista em `scripts/conquistas.gd`, salvas em `user://config.cfg` na seção `[conquistas]`). Ao desbloquear, sobe uma plaquinha com troféu na parte de baixo da tela. No menu inicial (e na tela final), **X / R** abre a lista. Para criar uma nova: acrescente uma linha em `Conquistas.LISTA` (texto em PT, tradução em `scripts/idioma.gd`) e chame `Jogo.desbloquear("identificador")` onde ela acontece; as de chegada ficam em `Fase._verificar_conquistas`.

### Chave e Blocos de Chave (passagem trancada)
Arraste `res://cenas/chave.tscn` para dentro da fase. Para os blocos, selecione a camada **BlocosChave** no painel Cena (toda fase já tem) e pinte com o pincel/retângulo como o terreno: cada tile pintado vira um Bloco de Chave no jogo. (Também dá para arrastar `res://cenas/bloco_chave.tscn` avulso; a origem dele é o canto de cima à esquerda.) Os blocos são sólidos (dá para escorregar e pular neles), mas não pegam gosma e nenhum Portal de Gosma passa por eles.
Ao encostar, a chave voa sozinha até a fechadura do bloco trancado mais perto dela (ease in/out), gira e destranca: todos os blocos da fase quebram em cascata. Se a run acabar, a chave volta voando e os blocos trancam de novo: toda run refaz a rota até a chave.

### Pixel Perdido (colecionável, opcional)

Arraste `cenas/pixel_perdido.tscn` do painel de arquivos para dentro da fase (um por fase, de preferência num segredo). Coleta no estilo Celeste: ao encostar (ganha um pouco de massa), ele passa a voar acima da slime com um leve atraso; só é coletado de verdade ao chegar à bandeira, voando para o slot da placa de conclusão (fase sem ele coletado mostra o slot vazio). Se a run acabar antes, ele voa de volta ao lugar. Perto dele a lupa mostra o pixel. A tela final mostra quantos foram achados.

### Câmera, segredos e zona de queda (opcional)

Sem nada configurado, a câmera e a morte por queda seguem o retângulo dos tiles desenhados. Para controlar à mão, adicione na fase nós **ReferenceRect** (filhos do nó `Fase`, qualquer nome, ex.: `Enquadramento`) e ajuste posição e tamanho no editor (só aparecem no editor):

- a câmera fica presa no retângulo onde a slime está e desliza para o próximo quando ela troca de retângulo;
- sair de todos os retângulos pelos lados ou por baixo é queda (para cima não há limite);
- retângulo menor que a tela é mostrado centralizado na horizontal e apoiado embaixo.

Exemplo de segredo: um retângulo para a área principal terminando na borda do buraco, e outro estreito cobrindo o buraco e a sala escondida. De cima o buraco parece mortal; ao cair nele, a câmera desce e revela o segredo.

Para criar uma fase nova: duplique qualquer cena em `fases/` (ex.: `04_minha_fase.tscn`). A câmera com *look-ahead* (que centraliza fases mais estreitas que a tela), fundo, rastro e HUD são criados automaticamente por `scripts/fase.gd`. Cada tile tem `16 px` (a câmera mostra `30 x 16,9` tiles). Não há paredes invisíveis: sair da tela pelos lados ou cair abaixo do terreno acaba a run.

## Arte e Ferramentas

Os sprites (`arte/slime.png`, `arte/olhos.png`, `arte/tiles.png`) seguem a paleta oficial em `scripts/paleta.gd`.

```sh
godot --headless --path . -s tools/gerar_arte.gd               # regera arte/slime.png, olhos.png e tiles.png
godot --headless --path . -s tools/gerar_fases.gd              # cria as fases ausentes (01 a 10) sem sobrescrever as existentes
godot --headless --path . -s tools/gerar_fases.gd -- --recriar # recria do zero o tileset e as 10 fases de exemplo (apaga suas edições!)
godot --headless --path . -s tools/teste.gd                    # roda a suíte de testes das mecânicas
```
