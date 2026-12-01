export const TICK_RATE = 60;
export const DT = 1 / TICK_RATE;

export const VIEW_W = 320;
export const VIEW_H = 180;
export const TILE_SIZE = 16;

export const LEVEL_COLS = 46;
export const LEVEL_ROWS = 12;
export const LEVEL_W = LEVEL_COLS * TILE_SIZE; // 736 px
export const LEVEL_H = LEVEL_ROWS * TILE_SIZE; // 192 px

/** Linha onde começa o chão sólido (y = 144 px). */
export const GROUND_ROW = 9;
export const GROUND_Y = GROUND_ROW * TILE_SIZE;

/** Limites das paredes de pedra musgosa nas pontas do corredor. */
export const WALL_LEFT_X = 2 * TILE_SIZE; // 32 px
export const WALL_RIGHT_X = (LEVEL_COLS - 2) * TILE_SIZE; // 704 px

/** Largura de cada faixa discreta de gosma no chão (meio tile = 8 px). */
export const STRIP_W = 8;
export const TOTAL_STRIPS = Math.floor(LEVEL_W / STRIP_W);

/** Massa total inicial (em gotas de gosma). */
export const MAX_MASS = 50;

/** Número de estágios visuais do corpo no slime.aseprite (stage0 = 1px .. stage8 = cheia). */
export const BODY_STAGE_COUNT = 9;

/** Posição inicial logo à frente da toca musgosa. */
export const SPAWN_X = 68;
export const SPAWN_Y = GROUND_Y;

/** Distância máxima em chão seco permitida no estágio de 1 pixel antes de se desfazer. */
export const LAST_PIXEL_MAX_DRY_DIST = 20;

/** Ticks de pausa cômica mostrando os olhos caídos e o último pixel antes de abrir o cartão do final. */
export const ENDING_REVEAL_DELAY_TICKS = 42;

/** Parâmetros de movimento e game feel. */
export const PHYS = {
  maxSpeedFull: 86,
  maxSpeedTiny: 40,
  accelGround: 520,
  /** Baixo de propósito: a gelatina escorrega um pouco antes de parar. */
  decelGround: 300,
  /** Frear contra o movimento ainda é mais firme que soltar o direcional. */
  turnGround: 640,
  accelAir: 460,
  decelAir: 260,
  jumpSpeedFull: 178,
  jumpSpeedTiny: 146,
  gravityRise: 460,
  gravityFall: 690,
  jumpCutMultiplier: 0.48,
  maxFallSpeed: 260,
  coyoteTicks: 6,
  jumpBufferTicks: 6,
} as const;
