import {
  DT,
  ENDING_REVEAL_DELAY_TICKS,
  GROUND_Y,
  LAST_PIXEL_MAX_DRY_DIST,
  MAX_MASS,
  PHYS,
  SPAWN_X,
  SPAWN_Y,
  STRIP_W,
  TOTAL_STRIPS,
  WALL_LEFT_X,
  WALL_RIGHT_X,
} from './constants';
import type { EndingId } from './endings';

export interface InputFrame {
  readonly left: boolean;
  readonly right: boolean;
  readonly jump: boolean;
}

export const EMPTY_INPUT: InputFrame = {
  left: false,
  right: false,
  jump: false,
};

export interface FallenEyes {
  x: number;
  y: number;
  vx: number;
  vy: number;
  settled: boolean;
}

export interface SlimeState {
  x: number;
  y: number;
  vx: number;
  vy: number;
  facing: 1 | -1;
  onGround: boolean;
  mass: number;
  coyoteTicks: number;
  jumpBufferTicks: number;
  /** Escala visual gelatinosa (squash & stretch). */
  squashX: number;
  squashY: number;
  /** Ticks restantes de expressão feliz ao reabsorver gosma. */
  happyTicks: number;
  /** Contador determinístico para piscada periódica dos olhos. */
  blinkTimer: number;
  /** Referência de x quando entrou em 1 pixel em chão seco. */
  lastPixelAnchorX: number | null;
  /** Faixa atual onde o centro da slime repousa. */
  currentStrip: number;
  /** Olhos órfãos após o último pixel se soltar no chão. */
  fallenEyes: FallenEyes | null;
  /** Distância percorrida rastejando no chão (dirige o ciclo de esticar/contrair). */
  crawlDist: number;
  /** No chão, ainda deslizando sem o jogador empurrar na direção do movimento. */
  sliding: boolean;
}

export type SimEvent =
  | { readonly kind: 'jumped'; readonly x: number; readonly y: number; readonly massRatio: number }
  | { readonly kind: 'landed'; readonly x: number; readonly y: number; readonly impact: number }
  | {
      readonly kind: 'dropped_goo';
      readonly strip: number;
      readonly x: number;
      readonly y: number;
      /** Altura da slime quando a gota saiu (no ar, ela pinga até o chão). */
      readonly fromY: number;
      readonly remainingMass: number;
    }
  | { readonly kind: 'cleaned_goo'; readonly strip: number; readonly x: number; readonly y: number; readonly newMass: number }
  | { readonly kind: 'entered_last_pixel'; readonly x: number; readonly y: number }
  | { readonly kind: 'dissolved_last_pixel'; readonly strip: number; readonly x: number; readonly y: number }
  | { readonly kind: 'ending_unlocked'; readonly id: EndingId };

export interface WorldProp {
  readonly kind:
    | 'capim_alto'
    | 'capim_medio'
    | 'capim_baixo'
    | 'pedra'
    | 'pedrinha'
    | 'toco'
    | 'cogumelo'
    | 'flor_amarela'
    | 'flor_branca'
    | 'placa';
  readonly x: number;
  readonly y: number;
  readonly layer: 'back' | 'front';
}

export interface WorldSign {
  readonly x: number;
  readonly lines: readonly [string, string];
}

export interface WorldState {
  tick: number;
  slime: SlimeState;
  /** Malha de gosma no chão: true = faixa de 8 px coberta pela gosma da slime. */
  goo: boolean[];
  /** Ticks recentes em que cada faixa mudou (para brilho/animação de pintura). */
  gooStampTick: number[];
  prevInput: InputFrame;
  pendingEnding: { id: EndingId; ticksLeft: number } | null;
  activeEnding: EndingId | null;
  events: SimEvent[];
}

/** Mapa vazio por enquanto: placas e objetos entram quando o nível for desenhado. */
export const WORLD_SIGNS: readonly WorldSign[] = [];

export const WORLD_PROPS: readonly WorldProp[] = [];

export function stripAtX(x: number): number {
  const idx = Math.floor(x / STRIP_W);
  if (idx < 0) return 0;
  if (idx >= TOTAL_STRIPS) return TOTAL_STRIPS - 1;
  return idx;
}

export function countGoo(world: Pick<WorldState, 'goo'>): number {
  let count = 0;
  for (let i = 0; i < world.goo.length; i++) {
    if (world.goo[i]) count++;
  }
  return count;
}

/**
 * Converte a massa (0..50) no estágio visual do corpo:
 * -1 = desfeita (0 px no corpo; o último pixel ficou no chão)
 *  0 = stage0 (literalmente 1 pixel!)
 *  8 = stage8 (slime cheia)
 */
export function bodyStageForMass(mass: number): number {
  if (mass <= 0) return -1;
  if (mass === 1) return 0;
  if (mass <= 4) return 1;
  if (mass <= 9) return 2;
  if (mass <= 15) return 3;
  if (mass <= 22) return 4;
  if (mass <= 29) return 5;
  if (mass <= 37) return 6;
  if (mass <= 44) return 7;
  return 8;
}

/** Metade da largura física de colisão horizontal da slime conforme o estágio. */
export function halfWidthForStage(stage: number): number {
  if (stage <= 0) return 2;
  if (stage <= 2) return 3;
  if (stage <= 4) return 4;
  if (stage <= 6) return 6;
  return 7;
}

export function activeSignForWorld(world: Readonly<WorldState>): WorldSign | null {
  if (world.activeEnding) return null;
  for (const sign of WORLD_SIGNS) {
    if (Math.abs(world.slime.x - sign.x) <= 24) {
      return sign;
    }
  }
  return null;
}

export function createWorld(): WorldState {
  const startStrip = stripAtX(SPAWN_X);
  return {
    tick: 0,
    slime: {
      x: SPAWN_X,
      y: SPAWN_Y,
      vx: 0,
      vy: 0,
      facing: 1,
      onGround: true,
      mass: MAX_MASS,
      coyoteTicks: PHYS.coyoteTicks,
      jumpBufferTicks: 0,
      squashX: 1,
      squashY: 1,
      happyTicks: 0,
      blinkTimer: 150,
      lastPixelAnchorX: null,
      currentStrip: startStrip,
      fallenEyes: null,
      crawlDist: 0,
      sliding: false,
    },
    goo: new Array<boolean>(TOTAL_STRIPS).fill(false),
    gooStampTick: new Array<number>(TOTAL_STRIPS).fill(-999),
    prevInput: EMPTY_INPUT,
    pendingEnding: null,
    activeEnding: null,
    events: [],
  };
}

function approach(current: number, target: number, maxDelta: number): number {
  if (current < target) return Math.min(target, current + maxDelta);
  if (current > target) return Math.max(target, current - maxDelta);
  return target;
}

function dropGooAt(world: WorldState, strip: number): void {
  const s = world.slime;
  if (world.goo[strip] || s.mass <= 0) return;

  world.goo[strip] = true;
  world.gooStampTick[strip] = world.tick;
  s.mass -= 1;

  const stripCenterX = strip * STRIP_W + STRIP_W * 0.5;
  if (s.mass > 0) {
    world.events.push({
      kind: 'dropped_goo',
      strip,
      x: stripCenterX,
      y: GROUND_Y,
      fromY: s.y,
      remainingMass: s.mass,
    });
    if (s.mass === 1) {
      s.lastPixelAnchorX = s.x;
      world.events.push({ kind: 'entered_last_pixel', x: s.x, y: s.y });
    }
  } else {
    // O último pixel grudou no chão! Os dois olhos saltam surpresos e caem na grama.
    s.vx = 0;
    s.vy = 0;
    s.fallenEyes = {
      x: s.x,
      y: s.y - 5,
      vx: s.facing * 14,
      vy: -96,
      settled: false,
    };
    world.pendingEnding = {
      id: 'the_last_pixel',
      ticksLeft: ENDING_REVEAL_DELAY_TICKS,
    };
    world.events.push({
      kind: 'dissolved_last_pixel',
      strip,
      x: stripCenterX,
      y: GROUND_Y,
    });
  }
}

function cleanGooAt(world: WorldState, strip: number): void {
  const s = world.slime;
  if (!world.goo[strip] || s.mass <= 0 || s.mass >= MAX_MASS) return;

  world.goo[strip] = false;
  world.gooStampTick[strip] = world.tick;
  s.mass += 1;
  s.happyTicks = 18;
  s.squashX = 1.18;
  s.squashY = 0.86;
  if (s.mass > 1) {
    s.lastPixelAnchorX = null;
  }
  world.events.push({
    kind: 'cleaned_goo',
    strip,
    x: strip * STRIP_W + STRIP_W * 0.5,
    y: GROUND_Y,
    newMass: s.mass,
  });
}

function stepFallenEyes(eyes: FallenEyes): void {
  if (eyes.settled) return;
  eyes.vy = Math.min(PHYS.maxFallSpeed, eyes.vy + PHYS.gravityFall * DT);
  eyes.x += eyes.vx * DT;
  eyes.y += eyes.vy * DT;
  if (eyes.x < WALL_LEFT_X + 4) eyes.x = WALL_LEFT_X + 4;
  if (eyes.x > WALL_RIGHT_X - 4) eyes.x = WALL_RIGHT_X - 4;
  if (eyes.y >= GROUND_Y) {
    eyes.y = GROUND_Y;
    if (Math.abs(eyes.vy) > 28) {
      eyes.vy = -eyes.vy * 0.32;
      eyes.vx *= 0.45;
    } else {
      eyes.vy = 0;
      eyes.vx = 0;
      eyes.settled = true;
    }
  }
}

export function step(world: WorldState, input: InputFrame): void {
  world.events = [];
  world.tick += 1;

  const s = world.slime;
  const jumpPressed = input.jump && !world.prevInput.jump;
  const jumpReleased = !input.jump && world.prevInput.jump;
  world.prevInput = {
    left: input.left,
    right: input.right,
    jump: input.jump,
  };

  if (s.fallenEyes) {
    stepFallenEyes(s.fallenEyes);
  }

  // Recupera squash & stretch suavemente a cada tick
  s.squashX = approach(s.squashX, 1, 3.4 * DT);
  s.squashY = approach(s.squashY, 1, 3.4 * DT);
  if (s.happyTicks > 0) s.happyTicks -= 1;

  s.blinkTimer -= 1;
  if (s.blinkTimer <= -8) {
    s.blinkTimer = 155 + ((world.tick * 17) % 70);
  }

  // Se já desbloqueou um final, congela o controle até o jogador reiniciar
  if (world.activeEnding) {
    return;
  }

  // Contagem regressiva cômica antes de abrir o cartão do final
  if (world.pendingEnding) {
    world.pendingEnding.ticksLeft -= 1;
    if (world.pendingEnding.ticksLeft <= 0) {
      const id = world.pendingEnding.id;
      world.pendingEnding = null;
      world.activeEnding = id;
      world.events.push({ kind: 'ending_unlocked', id });
    }
    return;
  }

  if (s.mass <= 0) {
    return;
  }

  // Escala de velocidade conforme a massa (em 1px ela anda curtinho e cômico)
  const massRatio = (s.mass - 1) / (MAX_MASS - 1);
  const topSpeed = PHYS.maxSpeedTiny + (PHYS.maxSpeedFull - PHYS.maxSpeedTiny) * massRatio;
  const jumpSpeed = PHYS.jumpSpeedTiny + (PHYS.jumpSpeedFull - PHYS.jumpSpeedTiny) * massRatio;

  const moveDir = (input.right ? 1 : 0) - (input.left ? 1 : 0);
  if (moveDir !== 0) {
    s.facing = moveDir > 0 ? 1 : -1;
  }

  if (s.onGround) {
    s.coyoteTicks = PHYS.coyoteTicks;
  } else if (s.coyoteTicks > 0) {
    s.coyoteTicks -= 1;
  }

  if (jumpPressed) {
    s.jumpBufferTicks = PHYS.jumpBufferTicks;
  } else if (s.jumpBufferTicks > 0) {
    s.jumpBufferTicks -= 1;
  }

  // Aceleração horizontal
  const targetVx = moveDir * topSpeed;
  const turning = moveDir !== 0 && s.vx !== 0 && Math.sign(s.vx) !== moveDir;
  const accel = s.onGround
    ? moveDir === 0
      ? PHYS.decelGround
      : turning
        ? PHYS.turnGround
        : PHYS.accelGround
    : moveDir !== 0
      ? PHYS.accelAir
      : PHYS.decelAir;
  s.vx = approach(s.vx, targetVx, accel * DT);
  s.sliding = s.onGround && Math.abs(s.vx) > 8 && (moveDir === 0 || turning);

  // Pulo com coyote time + jump buffer
  if (s.jumpBufferTicks > 0 && s.coyoteTicks > 0) {
    s.jumpBufferTicks = 0;
    s.coyoteTicks = 0;
    s.onGround = false;

    s.vy = -jumpSpeed;
    s.squashX = 0.76;
    s.squashY = 1.28;
    world.events.push({ kind: 'jumped', x: s.x, y: s.y, massRatio });
  }

  // Corte variável do pulo ao soltar o botão cedo
  if (jumpReleased && s.vy < 0) {
    s.vy *= PHYS.jumpCutMultiplier;
  }

  // Gravidade assimétrica
  if (!s.onGround) {
    const grav = s.vy < 0 ? PHYS.gravityRise : PHYS.gravityFall;
    s.vy = Math.min(PHYS.maxFallSpeed, s.vy + grav * DT);
  }

  // Movimento horizontal e colisão com as bordas do corredor
  const stage = bodyStageForMass(s.mass);
  const halfW = halfWidthForStage(stage);
  const prevX = s.x;
  s.x += s.vx * DT;
  if (s.x - halfW < WALL_LEFT_X) {
    s.x = WALL_LEFT_X + halfW;
    s.vx = 0;
  } else if (s.x + halfW > WALL_RIGHT_X) {
    s.x = WALL_RIGHT_X - halfW;
    s.vx = 0;
  }

  // Movimento vertical e pouso
  const wasOnGround = s.onGround;
  s.y += s.vy * DT;
  if (s.y >= GROUND_Y) {
    const impact = s.vy;
    s.y = GROUND_Y;
    s.vy = 0;
    s.onGround = true;

    if (!wasOnGround) {
      s.squashX = 1.28;
      s.squashY = 0.74;
      world.events.push({ kind: 'landed', x: s.x, y: s.y, impact });

    }
  } else {
    s.onGround = false;
  }

  if (s.onGround) {
    s.crawlDist += Math.abs(s.x - prevX);
  }

  // Interação contínua com as faixas de gosma (no chão e no ar, mesma regra):
  // - entrar numa faixa com gosma recolhe a gosma;
  // - entrar numa faixa seca deixa gosma na faixa que ficou para trás.
  // Assim o rastro nunca fica com buracos e só dá para ir até onde a massa alcança.
  if (s.mass > 0) {
    const newStrip = stripAtX(s.x);
    const prevStrip = s.currentStrip;

    if (newStrip !== prevStrip) {
      s.currentStrip = newStrip;

      if (world.goo[newStrip] && s.mass < MAX_MASS) {
        cleanGooAt(world, newStrip);
      } else if (!world.goo[newStrip]) {
        if (s.mass > 1) {
          if (!world.goo[prevStrip]) {
            dropGooAt(world, prevStrip);
          }
        } else {
          s.lastPixelAnchorX ??= s.x;
        }
      }
    } else if (s.onGround && !wasOnGround && s.mass === 1 && !world.goo[newStrip]) {
      s.lastPixelAnchorX ??= s.x;
    }

    // No estágio de 1 pixel em chão seco: anda alguns pixels cômicos com os zoiões e se desfaz
    if (
      s.onGround &&
      s.mass === 1 &&
      !world.goo[s.currentStrip] &&
      s.lastPixelAnchorX !== null &&
      Math.abs(s.x - s.lastPixelAnchorX) >= LAST_PIXEL_MAX_DRY_DIST
    ) {
      dropGooAt(world, s.currentStrip);
      return;
    }
  }
}
