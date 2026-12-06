# Slime Adventure — guia do jogo e de edição de fases

> README técnico (em inglês), arquitetura e licença: [`../README.md`](../README.md).

Jogo de plataforma de precisão e quebra-cabeça de rastro para a game jam **"The Last Pixel"** (entrega até 08/12/2026), feito em **Godot 4.7** (`480x270`, tiles de `16 px`).

A slime deixa rastro por onde encosta e encolhe estágio por estágio até sobrar **um único pixel** equilibrando dois olhões. Cada fase tem **3 runs**: o rastro fica no mapa para a tentativa seguinte, e correr sobre ele é de graça (e mais rápido). O movimento segue o Super Meat Boy: a slime anda por padrão, corre segurando **Correr** e acelera até a velocidade em vez de arrancar na hora. **Atravessar (Portal de Gosma):** quando a slime está a até 12 px de uma face pintada com gosma e há gosma também do outro lado, ela ganha um contorno de luz, a mira mostra um tracejado até a saída e o botão **Atravessar** leva ela através da parede, chão ou quina, em qualquer uma das **8 direções**. Sem gosma do outro lado, nada acontece. Atravessar não gasta massa e a saída dá um *coyote time* generoso para emendar um pulo no ar.

## Controles

Qualquer controle funciona: os botões valem pela **posição** (o de baixo pula em todos). As dicas
na tela mostram as letras do controle em uso (Xbox, Nintendo/8BitDo ou PlayStation; sem reconhecer,
Xbox). Em **Opções > Letras do controle** dá para fixar uma delas ou deixar no automático.

| Ação | Teclado | Controle (posição) | Xbox | Nintendo / 8BitDo | PlayStation |
|---|---|---|---|---|---|
| Andar / mirar o Atravessar (8 direções) | Setas / WASD | D-Pad ou analógico esquerdo | | | |
| Pular (soltar cedo = pulo curto) | C / Z / Espaço / K | baixo | **A** | **B** | **✕** |
| Correr (segurar) | Shift / J | esquerda ou gatilhos | **X**, LT, RT | **Y**, ZL, ZR | **□**, L2, R2 |
| Atravessar a gosma | X / L | cima ou ombros | **Y**, LB, RB | **X**, L, R | **△**, L1, R1 |
| Selecionar nos menus | Enter / Espaço / C / Z | baixo | **A** | **B** | **✕** |
| Voltar uma etapa nos menus (no menu de pausa, volta para o jogo) | Esc / Backspace | cima | **Y** | **X** | **△** |
| Reiniciar a run (gasta a run, como morrer) | R | Select | View | Select (`-`) | Share |
| Olhar o mapa (a câmera anda pela fase inteira; soltou, volta para a slime) | Segurar Q + Setas / WASD | analógico direito (ou segurar o clique dele + D-Pad) | | | |
| Pausa (continuar / reiniciar último ponto / reiniciar fase / opções / menu inicial); pausado, Start volta para o jogo de qualquer submenu | Esc ou P | Start | Menu | Start (`+`) | Options |
| Tela cheia | F11 | — |

**Na parede (estilo Super Meat Boy):** basta segurar na direção da parede no ar para deslizar devagar pintando a superfície; aperte **Pulo** para chutar para o outro lado (sem botão de agarrar).

## Regras

- Uma run termina quando a massa da slime acaba (ela se desfaz no último pixel), ao cair num abismo ou ao tentar atravessar sem gosma do outro lado.
- Depois de 3 runs sem alcançar a bandeira, a fase recomeça limpa (sem rastro): aparece FASE REINICIADA, toca uma descarga e a gosma some em onda a partir de onde a slime morreu, antes de ela renascer.
- **Atravessar:** a slime brilha quando está a até 12 px de uma face com gosma na direção mirada (ou para onde olha) e a face de saída também tem gosma; um tracejado mostra onde ela vai sair. Dá para apertar ou segurar o botão: segurando, ela entra sozinha no primeiro portal que aparecer na mira. Atravessa na horizontal, vertical ou diagonal na quina. A saída dá *coyote time* generoso.
- Gastam massa: pintar uma face seca nova e pular. Atravessar é de graça. Todos os ajustes de física e massa ficam em `@export` no `scripts/slime.gd` para calibrar direto no Inspector.

## Idioma

O jogo abre em **inglês** (padrão da jam). Para jogar em português: **Tab** na tela inicial, ou a opção de idioma nas Opções (menu inicial ou pausa). A escolha fica salva. Textos novos são escritos em português com `tr("...")` e a versão em inglês vai em `scripts/idioma.gd`.

## Medalhas

Cada fase tem 2 tempos no nó raiz (Inspector > **Medalhas**): `Tempo Ouro` e `Tempo Prata`, em segundos, contados no cronômetro da run (cada run nova volta a valer ouro); o menu de pausa mostra os 2 tempos. Até o `Tempo Ouro` é a **PASSAGEM DOURADA**; até o `Tempo Prata`, a **PASSAGEM NORMAL** (a travessia normal, luz branca): passa de fase. Acima dele a **passagem fecha** (não é medalha, é falha): a lâmpada do ralo pisca e apaga, a slime chega, mas a fase recomeça. O **Pixel Prismático é tudo ou nada**: carregando ele, a meta é a **PASSAGEM PRISMÁTICA** (medalha Pixel Perfeito no código, acima da dourada), chegar até `Tempo Ouro` + `Bonus Pixel` (o custo do desvio até ele, padrão 2 s); o HUD mostra "PASSAGEM PRISMÁTICA ATÉ" e a pausa mostra os 3 tempos. É o único jeito de coletar o pixel; se o tempo passa do ouro + bônus, o pixel **vai embora da fase**, esteja com a slime ou ainda no lugar (treme, sobe em ziguezague e some; escondido num segredo ainda fechado, some sem aparecer). Nessa run não dá para pegar de novo (se ele estava com a slime, o bônus continua valendo para a prata); na run seguinte ele está de volta no lugar. A chegada (nó **Bandeira**) aparece no jogo como um ralo no chão com um poste de lâmpada; a luz muda de cor conforme a medalha que ainda dá para pegar (passando do ouro, pisca leve uma vez com um som curto antes de ficar branca). Posicione ela no chão com espaço livre de ~1,5 tile à esquerda (poste) e 1 tile para cada lado (grade); desmarcando `Visual Ralo` no Inspector volta a bandeira antiga. Na placa de conclusão e na pausa, **REINICIAR ÚLTIMO PONTO** faz o mesmo que o Select (gasta a run e volta com a vida que sobrar, rastro mantido) e fica desabilitado na última vida; **REINICIAR FASE** recomeça a fase com as 3 runs.

A melhor medalha de cada fase fica salva. No menu inicial, **COMEÇAR JOGO** abre a lista de fases com a melhor medalha de cada uma: dá para entrar nas já vencidas (passagem normal ou melhor) e na seguinte à última vencida (a fase 1 sempre, marcada NOVA!); as outras aparecem trancadas. A lista abre na fase liberada mais adiantada. Cada fase vencida mostra também o melhor tempo de run sem o Pixel Prismático (relógio) e, se a fase tem um, o melhor tempo trazendo ele (salvos em `user://config.cfg` [tempos]). A pausa mostra os mesmos recordes da fase atual.

## Como editar e criar fases

As fases ficam em `fases/` e são carregadas automaticamente em ordem alfabética (`01_...`, `02_...`): para mudar a ordem, basta renomear o prefixo do arquivo. O número que aparece no jogo ("2. PRATELEIRAS DO MESTRE") vem dessa posição; no `nome_fase` da raiz da cena vai só o nome, sem número (nome novo = acrescentar a tradução em `scripts/idioma.gd`).

1. Abra o projeto no Godot e abra qualquer cena em `fases/` (por exemplo `fases/03_portal.tscn`).
2. Selecione o nó **Terreno** e, no painel **TileMap**, pinte o **único tile** (`solido`) com o botão esquerdo e apague com o botão direito (`@tool` desenha grama, bordas e cantos ao vivo).
3. Posicione o **Inicio** (onde a slime nasce) e a **Bandeira** (chegada).
4. Aperte **F6** para testar a fase aberta.

### Conquistas
8 conquistas dentro do jogo (lista em `scripts/conquistas.gd`, salvas em `user://config.cfg` na seção `[conquistas]`). Ao desbloquear, sobe uma plaquinha com troféu na parte de baixo da tela. No menu inicial (e na tela final), **X / R** abre a lista. Para criar uma nova: acrescente uma linha em `Conquistas.LISTA` (texto em PT, tradução em `scripts/idioma.gd`) e chame `Jogo.desbloquear("identificador")` onde ela acontece; as de chegada ficam em `Fase._verificar_conquistas`.

### Parede Falsa (passagem secreta)
Selecione a camada **ParedeFalsa** no painel Cena (toda fase já tem) e pinte com o mesmo tile do terreno por cima da zona secreta. No editor ela aparece levemente azulada; no jogo fica igual à terra e emenda com o terreno sem costura, mas não tem colisão: a slime passa por dentro. Quando a slime entra num trecho, a terra falsa some e aparece o fundo de uma caverna atrás dela; trechos separados revelam cada um por si. Enquanto fechada, esconde o que está atrás também do Olhar o mapa e da lupa do Pixel Prismático. Não pega gosma e não abre Portal de Gosma (é ar).

### Chave e Blocos de Chave (passagem trancada)
Arraste `res://cenas/chave.tscn` para dentro da fase. Para os blocos, selecione a camada **BlocosChave** no painel Cena (toda fase já tem) e pinte com o pincel/retângulo como o terreno: cada tile pintado vira um Bloco de Chave no jogo. (Também dá para arrastar `res://cenas/bloco_chave.tscn` avulso; a origem dele é o canto de cima à esquerda.) Os blocos são sólidos (dá para escorregar e pular neles), mas não pegam gosma e nenhum Portal de Gosma passa por eles.
Ao encostar, a chave voa sozinha até a fechadura do bloco trancado mais perto dela (ease in/out), gira e destranca: todos os blocos da fase quebram em cascata. Se a run acabar, a chave volta voando e os blocos trancam de novo: toda run refaz a rota até a chave.

### Pixel Prismático (colecionável, opcional; no código `PixelPerdido`)

Arraste `cenas/pixel_perdido.tscn` do painel de arquivos para dentro da fase (um por fase, de preferência num segredo). Coleta no estilo Celeste: ao encostar (ganha um pouco de massa), ele passa a voar acima da slime com um leve atraso; só é coletado de verdade ao chegar à bandeira, voando para o slot da placa de conclusão (fase sem ele coletado mostra o slot vazio). Se a run acabar antes, ele voa de volta ao lugar. Perto dele a lupa mostra o pixel. A tela final mostra quantos foram achados.

### Câmera, segredos e zona de queda (opcional)

Sem nada configurado, a câmera e a morte por queda seguem o retângulo dos tiles desenhados. Para controlar à mão, adicione na fase nós **ReferenceRect** (filhos do nó `Fase`, qualquer nome, ex.: `Enquadramento`) e ajuste posição e tamanho no editor (só aparecem no editor):

- a câmera fica presa no retângulo onde a slime está e desliza para o próximo quando ela troca de retângulo;
- sair de todos os retângulos pelos lados ou por baixo é queda (para cima não há limite);
- retângulo menor que a tela é mostrado centralizado na horizontal e apoiado embaixo.

Exemplo de segredo: um retângulo para a área principal terminando na borda do buraco, e outro estreito cobrindo o buraco e a sala escondida. De cima o buraco parece mortal; ao cair nele, a câmera desce e revela o segredo.

Para criar uma fase nova: duplique qualquer cena em `fases/` (ex.: `04_minha_fase.tscn`). A câmera com *look-ahead* (que centraliza fases mais estreitas que a tela), fundo, rastro e HUD são criados automaticamente por `scripts/fase.gd`. Cada tile tem `16 px` (a câmera mostra `30 x 16,9` tiles). Não há paredes invisíveis: sair da tela pelos lados ou cair abaixo do terreno acaba a run.

## Build para o navegador (itch.io)

O preset **Web** (`export_presets.cfg`) exporta todas as fases de `fases/` (só `tools/`, `.mcp/` e `build/` ficam de fora). Precisa dos templates de exportação do Godot 4.7.2 (Editor > Gerenciar Modelos de Exportação).

```sh
godot --headless --path . --export-release "Web" build/web/index.html
cd build/web && zip -r ../slime-adventure-web.zip .
```

No itch.io: Kind of project **HTML**, envie o zip e marque **This file will be played in the browser**; tamanho do embed 960x540 e botão de tela cheia ligado. É single-threaded, então não precisa ligar SharedArrayBuffer. Na web, a escala usa múltiplo inteiro quando a tela está perto de um e fracionada no resto (`Jogo._ajustar_escala_na_web`); a tela de carregamento usa o logo da Lovelex (`boot_splash`).

## Arte e Ferramentas

Os sprites (`arte/slime.png`, `arte/olhos.png`, `arte/tiles.png`) seguem a paleta oficial em `scripts/paleta.gd`.

O jogo abre com o logo do estúdio Lovelex Ideas (`arte/lovelex_ideas.png`, o mesmo do Kage Arena, desenhado na resolução real da janela para ficar nítido em tela cheia; cena `cenas/abertura.tscn`). Qualquer tecla, botão ou clique pula para o menu.

```sh
godot --headless --path . -s tools/teste.gd                    # roda a suíte de testes das mecânicas
godot --headless --path . -s tools/gerar_arte.gd               # (legado) regera slime, olhos, tiles e bloco_chave: sobrescreve a arte atual (pedra do Laboratório)
godot --headless --path . -s tools/gerar_fases.gd              # (legado) protótipos das fases: recriaria as fases cortadas, não use no jogo final
```
