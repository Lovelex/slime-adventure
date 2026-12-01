import { VIEW_H, VIEW_W } from '../sim';
import { PALETTE } from './palette';

/**
 * Fundo do Matagal em camadas de paralaxe: montanhas nevadas ao longe, serra azulada,
 * colinas verdes e a linha de mato. Cada camada é pintada uma vez num canvas que se
 * repete na horizontal (PERIOD px) e depois só é copiada com deslocamento por quadro.
 */

const PERIOD = 480;

interface Layer {
  readonly canvas: HTMLCanvasElement;
  /** Fração do deslocamento da câmera (0 = parado, 1 = anda junto com o chão). */
  readonly factor: number;
}

interface Peak {
  readonly x: number;
  /** Topo do pico em y de tela. */
  readonly top: number;
  /** Pixels de descida por pixel na horizontal. */
  readonly slope: number;
}

function hash(n: number): number {
  let h = (n * 374761393) | 0;
  h = Math.imul(h ^ (h >>> 13), 1274126177);
  return ((h ^ (h >>> 16)) >>> 0) / 4294967295;
}

/** Distância horizontal com repetição a cada PERIOD. */
function wrapDx(x: number, px: number): number {
  let dx = (x - px) % PERIOD;
  if (dx > PERIOD / 2) dx -= PERIOD;
  if (dx < -PERIOD / 2) dx += PERIOD;
  return dx;
}

function makeCanvas(): [HTMLCanvasElement, CanvasRenderingContext2D] {
  const canvas = document.createElement('canvas');
  canvas.width = PERIOD;
  canvas.height = VIEW_H;
  const ctx = canvas.getContext('2d');
  if (!ctx) throw new Error('canvas 2d indisponível');
  ctx.imageSmoothingEnabled = false;
  return [canvas, ctx];
}

/** Serra de picos em degraus: luz na encosta esquerda, sombra na direita, neve no topo. */
function paintMountains(
  peaks: readonly Peak[],
  colors: { light: string; shade: string; snow: string; snowShade: string },
  snowDepth: number,
  step: number,
): HTMLCanvasElement {
  const [canvas, ctx] = makeCanvas();
  for (let x = 0; x < PERIOD; x++) {
    let bestY = VIEW_H;
    let best: Peak | null = null;
    let bestDx = 0;
    for (const p of peaks) {
      const dx = wrapDx(x, p.x);
      const y = p.top + Math.abs(dx) * p.slope;
      if (y < bestY) {
        bestY = y;
        best = p;
        bestDx = dx;
      }
    }
    if (!best) continue;
    const y0 = Math.floor(bestY / step) * step;
    const sunny = bestDx <= 0;
    ctx.fillStyle = sunny ? colors.light : colors.shade;
    ctx.fillRect(x, y0, 1, VIEW_H - y0);

    // Neve: desce mais na encosta iluminada, com borda serrilhada
    const jag = Math.floor(hash(x * 7 + best.x) * 4) - 1;
    const snowBottom = best.top + snowDepth + jag + (sunny ? 2 : 0);
    if (y0 < snowBottom) {
      ctx.fillStyle = sunny ? colors.snow : colors.snowShade;
      ctx.fillRect(x, y0, 1, Math.max(1, snowBottom - y0));
    }
  }
  return canvas;
}

/** Colinas arredondadas com topo iluminado. */
function paintHills(): HTMLCanvasElement {
  const [canvas, ctx] = makeCanvas();
  const humps = [
    { x: 30, r: 70, top: 100 },
    { x: 150, r: 90, top: 96 },
    { x: 260, r: 60, top: 106 },
    { x: 360, r: 85, top: 98 },
    { x: 450, r: 55, top: 108 },
  ];
  for (let x = 0; x < PERIOD; x++) {
    let bestY = VIEW_H;
    for (const h of humps) {
      const dx = wrapDx(x, h.x);
      if (Math.abs(dx) >= h.r) continue;
      const t = dx / h.r;
      const y = h.top + (1 - Math.sqrt(1 - t * t)) * 40;
      if (y < bestY) bestY = y;
    }
    const y0 = Math.floor(bestY);
    if (y0 >= VIEW_H) continue;
    ctx.fillStyle = PALETTE.hillFar;
    ctx.fillRect(x, y0, 1, VIEW_H - y0);
    ctx.fillStyle = PALETTE.hillFarLight;
    ctx.fillRect(x, y0, 1, 2);
  }
  return canvas;
}

/** Linha de mato fechado logo atrás do chão: copas baixas e lâminas de capim. */
function paintBrush(): HTMLCanvasElement {
  const [canvas, ctx] = makeCanvas();
  const base = 126;
  for (let x = 0; x < PERIOD; x++) {
    // Ondulação de moitas em blocos de 2 px
    const bx = Math.floor(x / 2) * 2;
    const wave = Math.sin(bx * 0.09) * 3 + Math.sin(bx * 0.23 + 1.3) * 2;
    const y0 = Math.round(base - 4 + wave);
    ctx.fillStyle = PALETTE.hillNear;
    ctx.fillRect(x, y0, 1, VIEW_H - y0);
    ctx.fillStyle = PALETTE.hillNearDark;
    ctx.fillRect(x, y0 + 6, 1, VIEW_H - y0 - 6);
    // Lâminas de capim saindo do topo
    const r = hash(x * 3 + 11);
    if (r > 0.72) {
      const tall = 2 + Math.floor(hash(x + 91) * 4);
      ctx.fillStyle = PALETTE.hillNear;
      ctx.fillRect(x, y0 - tall, 1, tall);
    }
  }
  return canvas;
}

export class ParallaxBackdrop {
  private layers: Layer[] | null = null;

  private build(): Layer[] {
    const far = paintMountains(
      [
        { x: 40, top: 30, slope: 1.1 },
        { x: 130, top: 52, slope: 1.4 },
        { x: 220, top: 22, slope: 0.9 },
        { x: 330, top: 46, slope: 1.2 },
        { x: 420, top: 34, slope: 1.0 },
      ],
      {
        light: PALETTE.mountFar,
        shade: PALETTE.mountFarShade,
        snow: PALETTE.snow,
        snowShade: PALETTE.snowShade,
      },
      22,
      2,
    );
    const mid = paintMountains(
      [
        { x: 0, top: 78, slope: 0.8 },
        { x: 95, top: 70, slope: 1.0 },
        { x: 190, top: 84, slope: 0.7 },
        { x: 290, top: 66, slope: 0.9 },
        { x: 395, top: 80, slope: 0.8 },
      ],
      {
        light: PALETTE.mountMid,
        shade: PALETTE.mountMidShade,
        snow: PALETTE.snowShade,
        snowShade: PALETTE.mountFar,
      },
      6,
      2,
    );
    return [
      { canvas: far, factor: 0.06 },
      { canvas: mid, factor: 0.14 },
      { canvas: paintHills(), factor: 0.3 },
      { canvas: paintBrush(), factor: 0.55 },
    ];
  }

  draw(ctx: CanvasRenderingContext2D, camX: number, tick: number): void {
    this.layers ??= this.build();

    // Céu em faixas sólidas
    ctx.fillStyle = PALETTE.skyTop;
    ctx.fillRect(0, 0, VIEW_W, 46);
    ctx.fillStyle = PALETTE.skyMid;
    ctx.fillRect(0, 46, VIEW_W, 40);
    ctx.fillStyle = PALETTE.skyHorizon;
    ctx.fillRect(0, 86, VIEW_W, VIEW_H - 86);

    this.drawClouds(ctx, camX, tick);

    for (const layer of this.layers) {
      const off = ((Math.floor(camX * layer.factor) % PERIOD) + PERIOD) % PERIOD;
      ctx.drawImage(layer.canvas, -off, 0);
      if (PERIOD - off < VIEW_W) {
        ctx.drawImage(layer.canvas, PERIOD - off, 0);
      }
    }
  }

  private drawClouds(ctx: CanvasRenderingContext2D, camX: number, tick: number): void {
    const clouds = [
      { x: 20, y: 14, w: 40 },
      { x: 120, y: 30, w: 26 },
      { x: 200, y: 10, w: 52 },
      { x: 300, y: 24, w: 32 },
      { x: 400, y: 16, w: 44 },
    ];
    const drift = Math.floor(tick / 20);
    const span = VIEW_W + 120;
    for (const c of clouds) {
      const sx =
        ((((c.x - Math.floor(camX * 0.04) - drift) % span) + span) % span) - 60;
      const h = 8;
      // Base achatada e duas "bolas" em degraus
      ctx.fillStyle = PALETTE.cloudShadow;
      ctx.fillRect(sx, c.y + h - 2, c.w, 2);
      ctx.fillStyle = PALETTE.cloudLight;
      ctx.fillRect(sx + 2, c.y + 2, c.w - 4, h - 4);
      ctx.fillRect(sx, c.y + 4, c.w, h - 6);
      ctx.fillRect(sx + Math.floor(c.w * 0.2), c.y - 2, Math.floor(c.w * 0.35), 5);
      ctx.fillRect(sx + Math.floor(c.w * 0.5), c.y, Math.floor(c.w * 0.3), 3);
    }
  }
}
