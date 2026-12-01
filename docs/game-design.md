# Slime Adventure — Documento de Game Design (Macro + MVP)

- **Evento:** Game Jam (entrega até **08/12/2026**)
- **Tema da Jam:** *"The Last Pixel"*
- **Gênero:** Plataforma 2D de exploração cômica e múltiplos finais (inspirado em *Reventure*)
- **Estética:** Pixel art nativa (`320x180`, tiles `16x16`), bioma inicial **Matagal**

---

## 1. Conceito Central (High Concept)

Você controla uma slime fofa e gelatinosa com dois olhos expressivos. Cada passo em chão seco deixa um rastro brilhante da própria gosma dela grudado na grama, fazendo o corpo encolher estágio por estágio até restar **um único pixel** sustentando dois olhos gigantescos ("zoião").

- **Ida e volta tática:** voltar por cima da própria gosma limpa o chão e devolve cada gota de massa ao corpo da slime.
- **Mesma regra no ar:** pulando ela continua pingando gosma no chão seco, e passar por cima do próprio rastro recolhe a gosma ([[0003-gosma-mesma-regra-no-ar-e-final-unico]]).
- **Filosofia Reventure:** morrer, encolher demais, descobrir atalhos ou interagir de formas absurdas com o mundo não é "Game Over" comum — cada desfecho inusitado registra um **Final numerado** na galeria da partida e retorna rápido ao início mantendo o catálogo desbloqueado.

---

## 2. Visão Macro do Jogo Completo (Roadmap até dia 08/12)

Embora o foco atual seja **game feel, arte base e 2 finais**, a arquitetura já prevê a expansão estilo *Reventure*:

### 2.1 Absorção de Itens
Como o corpo da slime é gelatinoso, itens coletados ficam visíveis dentro dela (ou alteram sua propriedade física) e exigem um tamanho mínimo para caberem:
- **Semente Pesada / Pedregulho:** impede vento forte, afunda na água, quebra tábuas frágeis ao cair com massa cheia, mas cai do corpo se a slime encolher abaixo de certo tamanho.
- **Fruta Picante / Brasa:** muda a cor da gosma para laranja quente e queima moitas espinhosas do Matagal por onde o rastro passa.
- **Bolha de Orvalho:** recarga extra temporária de massa além do limite inicial, permitindo cruzar desertos de terra seca mais longos.
- **Chave / Coroa Antiga:** pesada; carregá-la consome o dobro de gosma por faixa seca, exigindo planejar rotas pré-lubrificadas (deixar gosma, voltar ou usar declives).

### 2.2 Finais que Liberam Outros Finais (Meta-Progressão)
Ao estilo *Reventure*, certos finais deixam alterações permanentes opcionais no mundo entre tentativas:
- Desfazer-se num local específico pode fazer brotar um **Cogumelo de Gosma** na run seguinte (trampolim natural).
- Completar um final que derruba uma ponte ou abre um portão no Matagal mantém o atalho destravado para alcançar áreas mais distantes com massa suficiente.
- Um painel compacto (**Grimório de Finais**) lista silhuetas/dicas curtas dos finais faltantes.

---

## 3. Escopo do Marco Atual (Foco: Feel, Arte & 2 Finais)

Nesta primeira entrega jogável focamos exclusivamente em:
1. **Sensação de controle (Game Feel):**
   - Aceleração responsiva, *coyote time* (`6` frames), *jump buffer* (`6` frames), gravidade assimétrica (queda mais firme que subida) e *squash & stretch* gelatinoso no pulo, pouso e reabsorção.
   - Velocidade e altura do pulo levemente ajustadas nos estágios minúsculos (em 1 pixel ela anda mais curtinho e trêmulo para valorizar a piada visual antes de sumir).
2. **Identidade visual da Slime + Olhos ("Zoião"):**
   - 9 estágios desenhados em `.aseprite` (bola de `16x14` px cheia até `1x1` px), com poses de rastejar, pular, cair e pousar.
   - Os 2 olhos permanecem grandes em todos os estágios: quando o corpo diminui, as pupilas arregalam e os olhos saltam para fora da silhueta até sobrarem dois olhões equilibrados em cima de 1 pixel rosa.
3. **Bioma Matagal (baseado na abertura campestre de *Reventure*):**
   - Céu claro, nuvens blocadas e fundo em paralaxe (montanhas nevadas, serra azulada, colinas e mato). Por ora o mapa fica vazio e a terra é lisa; os objetos entram quando o nível for desenhado ([[0004-visual-slime-esferica-rastejando-e-tela-limpa]]).
4. **Primeiro Cenário (Reta para a Direita) e os 2 Primeiros Finais:**
   - **Final #1 — "The Last Pixel":** andar direto para a direita pelo chão seco consome toda a massa até o estágio de 1 pixel; dar mais alguns passinhos solta o último pixel no chão, os dois olhos piscam no ar, caem na grama e abrem o cartão do Final #1.
   - **Final #2:** a definir. O antigo "Poupadora de Gosma" saiu porque o pulo não economiza mais gosma.

---

## 4. Suposições Explícitas & TODOs de Design

Para evitar regras implícitas não especificadas, registramos as escolhas conservadoras adotadas neste MVP (fáceis de alterar):
- **Cor inicial da slime:** Rosa-amora (`#e85d88` / brilho `#ffb3c9` / contorno `#4a182c`) para garantir contraste imediato sobre grama verde, terra marrom e céu azul, inclusive quando reduzida a 1 pixel. *(TODO: confirmar com o diretor se mantém rosa-amora ou troca para azul/verde-limão).*
- **2º Final:** retirado por enquanto; definir um novo gatilho com o diretor.
- **Conservação estrita:** `slime.mass + gosmaNoChao === MAX_MASS` (52 unidades em faixas de 8 px). Pisar sobre gosma com `mass < MAX_MASS` sempre limpa o chão e restaura 1 unidade.
