import {
  bodyStageForMass,
  DT,
  GROUND_ROW,
  GROUND_Y,
  LEVEL_COLS,
  LEVEL_ROWS,
  LEVEL_W,
  STRIP_W,
  TILE_SIZE,
  VIEW_H,
  VIEW_W,
  WORLD_PROPS,
  type EndingId,
  type SimEvent,
  type WorldProp,
  type WorldState,
} from '../sim';
import type { GameArt, LoadedSprite } from './artTypes';
import { PALETTE } from './palette';
import { ParallaxBackdrop } from './parallax';
import { drawEndingModal, drawGalleryModal, drawHud } from './uiRenderer';

interface FxParticle {
  x: number;
  y: number;
  vx: number;
  vy: number;
  life: number;
  maxLife: number;
  size: number;
  color: string;
  gravity: number;
}

export class WorldRenderer {
  private camX = 0;
  private particles: FxParticle[] = [];
  private shakeTicks = 0;
  private readonly backdrop = new ParallaxBackdrop();

  constructor() {
    this.camX = 0;
  }

  resetCamera(): void {
    this.camX = 0;
    this.particles = [];
    this.shakeTicks = 0;
  }

  consumeEvents(events: readonly SimEvent[], tick: number): void {
    for (let i = 0; i < events.length; i++) {
      const ev = events[i]!;
      const seed = tick * 13 + i * 7;

      if (ev.kind === 'dropped_goo') {
        if (ev.fromY < ev.y - 4) {
          this.spawnFallingDrip(ev.x, ev.fromY - 3);
        } else {
          this.spawnDropParticles(ev.x, ev.y - 1, seed, 2);
        }
      } else if (ev.kind === 'cleaned_goo') {
        this.spawnSlurpParticles(ev.x, ev.y - 2, seed);
      } else if (ev.kind === 'jumped') {
        this.spawnJumpParticles(ev.x, ev.y - 1, seed);
      } else if (ev.kind === 'landed') {
        this.spawnJumpParticles(ev.x, ev.y - 1, seed + 3);
      } else if (ev.kind === 'entered_last_pixel') {
        this.shakeTicks = 6;
      } else if (ev.kind === 'dissolved_last_pixel') {
        this.shakeTicks = 14;
        this.spawnDissolveBurst(ev.x, ev.y - 2, seed);
      }
    }
  }

  stepVisuals(): void {
    if (this.shakeTicks > 0) this.shakeTicks -= 1;

    for (let i = this.particles.length - 1; i >= 0; i--) {
      const p = this.particles[i]!;
      p.life -= 1;
      if (p.life <= 0) {
        this.particles.splice(i, 1);
        continue;
      }
      p.vy += p.gravity * DT;
      p.x += p.vx * DT;
      p.y += p.vy * DT;
      if (p.y > GROUND_Y && p.gravity > 0) {
        p.y = GROUND_Y;
        p.vx *= 0.5;
        p.vy = 0;
      }
    }
  }

  private spawnDropParticles(x: number, y: number, seed: number, count: number): void {
    for (let k = 0; k < count; k++) {
      const dir = (seed + k) % 2 === 0 ? -1 : 1;
      const speedX = 12 + ((seed * (k + 3)) % 22);
      const speedY = 34 + ((seed * (k + 5)) % 26);
      this.particles.push({
        x,
        y,
        vx: dir * speedX,
        vy: -speedY,
        life: 16 + (k % 6),
        maxLife: 22,
        size: 1 + ((seed + k) % 2),
        color: k % 2 === 0 ? PALETTE.slimeLight : PALETTE.slimeMid,
        gravity: 280,
      });
    }
  }

  /** Gota que pinga da slime no ar até o chão. */
  private spawnFallingDrip(x: number, y: number): void {
    this.particles.push({
      x,
      y,
      vx: 0,
      vy: 20,
      life: 40,
      maxLife: 40,
      size: 2,
      color: PALETTE.slimeMid,
      gravity: 420,
    });
  }

  private spawnSlurpParticles(x: number, y: number, seed: number): void {
    for (let k = 0; k < 3; k++) {
      const offset = (k - 1) * 3;
      this.particles.push({
        x: x + offset,
        y,
        vx: -offset * 3,
        vy: -(38 + ((seed + k * 9) % 20)),
        life: 14,
        maxLife: 14,
        size: k === 1 ? 2 : 1,
        color: k === 1 ? PALETTE.slimeSpecular : PALETTE.slimeLight,
        gravity: -40,
      });
    }
  }

  private spawnJumpParticles(x: number, y: number, seed: number): void {
    const colors = [PALETTE.grassTop, PALETTE.slimeLight, PALETTE.grassMid];
    for (let k = 0; k < 4; k++) {
      const dir = k < 2 ? -1 : 1;
      this.particles.push({
        x: x + dir * 2,
        y,
        vx: dir * (16 + ((seed + k * 11) % 24)),
        vy: -(28 + ((seed + k * 7) % 30)),
        life: 15,
        maxLife: 15,
        size: 1,
        color: colors[k % colors.length]!,
        gravity: 260,
      });
    }
  }

  private spawnDissolveBurst(x: number, y: number, seed: number): void {
    for (let k = 0; k < 10; k++) {
      const angleStep = k - 4.5;
      this.particles.push({
        x,
        y,
        vx: angleStep * 14,
        vy: -(45 + ((seed + k * 13) % 45)),
        life: 26,
        maxLife: 26,
        size: k % 3 === 0 ? 2 : 1,
        color: k % 2 === 0 ? PALETTE.slimeSpecular : PALETTE.slimeMid,
        gravity: 290,
      });
    }
  }

  render(
    ctx: CanvasRenderingContext2D,
    world: Readonly<WorldState>,
    art: GameArt,
    opts: {
      readonly unlockedEndings: ReadonlySet<EndingId>;
      readonly wasNewUnlock: boolean;
      readonly galleryOpen: boolean;
    },
  ): void {
    ctx.imageSmoothingEnabled = false;

    // Câmera horizontal suave acompanhando a slime (com leve avanço na direção do olhar)
    const lookAhead = world.slime.facing * 22;
    const targetCamX = Math.max(
      0,
      Math.min(LEVEL_W - VIEW_W, world.slime.x + lookAhead - VIEW_W * 0.42),
    );
    this.camX += (targetCamX - this.camX) * 0.14;

    const shakeX =
      this.shakeTicks > 0 ? (this.shakeTicks % 2 === 0 ? 1 : -1) : 0;
    const shakeY =
      this.shakeTicks > 4 ? (this.shakeTicks % 3 === 0 ? -1 : 0) : 0;

    const camXInt = Math.max(0, Math.min(LEVEL_W - VIEW_W, Math.round(this.camX) + shakeX));
    const camYInt = 6 + shakeY; // Mostra céu amplo + 30 px de subsolo na base

    this.backdrop.draw(ctx, camXInt, world.tick);
    this.drawPropsLayer(ctx, art.props, world, camXInt, camYInt, 'back');
    this.drawTiles(ctx, art.tiles, camXInt, camYInt);
    this.drawGooTrail(ctx, world, camXInt, camYInt);
    this.drawSlimeAndEyes(ctx, world, art, camXInt, camYInt);
    this.drawPropsLayer(ctx, art.props, world, camXInt, camYInt, 'front');
    this.drawParticles(ctx, camXInt, camYInt);

    // Lupa pixelada especial quando está em 1 pixel ou acabou de se desfazer
    if (!world.activeEnding && !opts.galleryOpen && world.slime.mass <= 1) {
      this.drawLastPixelMagnifier(ctx, world, camXInt, camYInt);
    }

    drawHud(ctx, world);

    if (opts.galleryOpen && !world.activeEnding) {
      drawGalleryModal(ctx, opts.unlockedEndings);
    } else if (world.activeEnding) {
      drawEndingModal(ctx, world.activeEnding, opts.unlockedEndings, opts.wasNewUnlock);
    }
  }

  private drawSpriteTagFrame(
    ctx: CanvasRenderingContext2D,
    spr: LoadedSprite,
    tagName: string,
    variantIndex: number,
    dx: number,
    dy: number,
  ): void {
    const tag = spr.tags[tagName];
    if (!tag) return;
    const count = tag.to - tag.from + 1;
    const frameIdx = tag.from + (((variantIndex % count) + count) % count);
    const f = spr.frames[frameIdx];
    if (!f) return;
    ctx.drawImage(spr.image, f.x, f.y, f.w, f.h, dx, dy, f.w, f.h);
  }

  private drawTiles(
    ctx: CanvasRenderingContext2D,
    tilesSpr: LoadedSprite | null,
    camX: number,
    camY: number,
  ): void {
    const firstCol = Math.max(0, Math.floor(camX / TILE_SIZE) - 1);
    const lastCol = Math.min(LEVEL_COLS - 1, Math.ceil((camX + VIEW_W) / TILE_SIZE) + 1);

    for (let col = firstCol; col <= lastCol; col++) {
      const screenX = col * TILE_SIZE - camX;
      const isWall = col < 2 || col >= LEVEL_COLS - 2;

      if (isWall) {
        for (let row = 3; row < LEVEL_ROWS; row++) {
          const screenY = row * TILE_SIZE - camY;
          if (tilesSpr) {
            const wallTag = row === 3 ? 'pedra.musgo' : 'pedra.bloco';
            this.drawSpriteTagFrame(ctx, tilesSpr, wallTag, col + row, screenX, screenY);
          } else {
            ctx.fillStyle = PALETTE.stoneMid;
            ctx.fillRect(screenX, screenY, TILE_SIZE, TILE_SIZE);
          }
        }
        continue;
      }

      for (let row = GROUND_ROW; row < LEVEL_ROWS; row++) {
        const screenY = row * TILE_SIZE - camY;
        const hash = col * 7 + row * 13;

        if (!tilesSpr) {
          ctx.fillStyle = row === GROUND_ROW ? PALETTE.grassMid : PALETTE.dirtMid;
          ctx.fillRect(screenX, screenY, TILE_SIZE, TILE_SIZE);
          continue;
        }

        if (row === GROUND_ROW) {
          if (col === 2) {
            this.drawSpriteTagFrame(ctx, tilesSpr, 'grama.borda.esq', 0, screenX, screenY);
          } else if (col === LEVEL_COLS - 3) {
            this.drawSpriteTagFrame(ctx, tilesSpr, 'grama.borda.dir', 0, screenX, screenY);
          } else {
            this.drawSpriteTagFrame(ctx, tilesSpr, 'grama.topo', hash, screenX, screenY);
          }
        } else if (row === GROUND_ROW + 1) {
          this.drawSpriteTagFrame(ctx, tilesSpr, 'terra.miolo', hash, screenX, screenY);
        } else {
          this.drawSpriteTagFrame(ctx, tilesSpr, 'terra.fundo', hash, screenX, screenY);
        }
      }
    }
  }

  private drawPropsLayer(
    ctx: CanvasRenderingContext2D,
    propsSpr: LoadedSprite | null,
    world: Readonly<WorldState>,
    camX: number,
    camY: number,
    layer: WorldProp['layer'],
  ): void {
    if (!propsSpr) return;

    for (const prop of WORLD_PROPS) {
      if (prop.layer !== layer) continue;
      const tag = propsSpr.tags[prop.kind];
      if (!tag) continue;
      const frameIdx = tag.from;
      const f = propsSpr.frames[frameIdx];
      if (!f) continue;

      const anchor = propsSpr.points['base']?.[frameIdx] ?? { x: 24, y: 47 };
      let swayX = 0;
      if (prop.kind.startsWith('capim')) {
        const dist = world.slime.x - prop.x;
        if (Math.abs(dist) < 10 && world.slime.mass > 0) {
          swayX = dist >= 0 ? -1 : 1;
        } else if (Math.floor((world.tick + prop.x) / 45) % 4 === 0) {
          swayX = 1;
        }
      }

      const dx = Math.round(prop.x - anchor.x - camX + swayX);
      const dy = Math.round(prop.y - anchor.y - 1 - camY);
      if (dx + f.w < -8 || dx > VIEW_W + 8) continue;

      ctx.drawImage(propsSpr.image, f.x, f.y, f.w, f.h, dx, dy, f.w, f.h);
    }
  }

  /**
   * Rastro de gosma vivo: superfície ondulando, brilho que corre, gota fresca que
   * espirra e assenta, bolhas que sobem e estouram, pingos escorrendo pela grama.
   */
  private drawGooTrail(
    ctx: CanvasRenderingContext2D,
    world: Readonly<WorldState>,
    camX: number,
    camY: number,
  ): void {
    const surfaceY = GROUND_Y - camY;
    const t = world.tick;
    const startStrip = Math.max(0, Math.floor(camX / STRIP_W) - 1);
    const endStrip = Math.min(world.goo.length - 1, Math.ceil((camX + VIEW_W) / STRIP_W) + 1);
    const dissolvedStrip = world.slime.mass === 0 ? world.slime.currentStrip : -1;

    for (let i = startStrip; i <= endStrip; i++) {
      if (!world.goo[i]) continue;
      const sx = i * STRIP_W - camX;

      if (i === dissolvedStrip) {
        const px = sx + Math.floor(STRIP_W / 2);
        const pulse = Math.floor(t / 10) % 2 === 0;
        ctx.fillStyle = PALETTE.slimeOutline;
        ctx.fillRect(px - 1, surfaceY - 2, 3, 3);
        ctx.fillStyle = pulse ? PALETTE.slimeSpecular : PALETTE.slimeMid;
        ctx.fillRect(px, surfaceY - 1, 1, 1);
        continue;
      }

      const prevWet = i > 0 && world.goo[i - 1] && i - 1 !== dissolvedStrip;
      const nextWet = i < world.goo.length - 1 && world.goo[i + 1] && i + 1 !== dissolvedStrip;
      const x0 = prevWet ? sx : sx + 1;
      const x1 = nextWet ? sx + STRIP_W : sx + STRIP_W - 1;

      // Gota recém-caída: espirra mais alta e assenta
      const age = t - world.gooStampTick[i]!;
      const fresh = age < 4 ? 2 : age < 12 ? 1 : 0;

      for (let x = x0; x < x1; x++) {
        const wx = x + camX;
        // Ondulação lenta que corre pela gosma
        const ripple = Math.sin(wx * 0.45 - t * 0.09) > 0.8 ? 1 : 0;
        let h = 2 + ripple + fresh;
        if ((x === x0 && !prevWet) || (x === x1 - 1 && !nextWet)) h = Math.max(1, h - 1);
        const top = surfaceY - h;
        ctx.fillStyle = PALETTE.slimeOutline;
        ctx.fillRect(x, top - 1, 1, h + 3);
        ctx.fillStyle = PALETTE.slimeMid;
        ctx.fillRect(x, top, 1, h + 1);
        ctx.fillStyle = PALETTE.slimeShadow;
        ctx.fillRect(x, surfaceY + 1, 1, 1);
        // Brilho úmido que desliza
        const glint = (((wx + Math.floor(t / 3)) % 19) + 19) % 19;
        ctx.fillStyle = glint === 0 || glint === 1 ? PALETTE.slimeSpecular : PALETTE.slimeLight;
        ctx.fillRect(x, top, 1, 1);
      }
      if (!prevWet) {
        ctx.fillStyle = PALETTE.slimeOutline;
        ctx.fillRect(x0 - 1, surfaceY - 1, 1, 2);
      }
      if (!nextWet) {
        ctx.fillStyle = PALETTE.slimeOutline;
        ctx.fillRect(x1, surfaceY - 1, 1, 2);
      }

      // Bolha que sobe e estoura
      const cycle = (t + i * 37) % 170;
      if (cycle < 24 && x1 - x0 >= 5) {
        const bx = x0 + 2 + ((i * 3) % Math.max(1, x1 - x0 - 4));
        if (cycle < 16) {
          const r = cycle < 8 ? 1 : 2;
          ctx.fillStyle = PALETTE.slimeOutline;
          ctx.fillRect(bx - 1, surfaceY - 3 - r, r + 2, r + 1);
          ctx.fillStyle = PALETTE.slimeLight;
          ctx.fillRect(bx, surfaceY - 2 - r, r, r);
          ctx.fillStyle = PALETTE.slimeSpecular;
          ctx.fillRect(bx, surfaceY - 2 - r, 1, 1);
        } else if (cycle < 19) {
          ctx.fillStyle = PALETTE.slimeSpecular;
          ctx.fillRect(bx - 1, surfaceY - 6, 1, 1);
          ctx.fillRect(bx + 2, surfaceY - 7, 1, 1);
        }
      }

      // Pingo escorrendo pela franja da grama (estica e encolhe)
      const dripX = x0 + ((i * 3) % 5);
      if (dripX < x1 - 1) {
        const dripH = 2 + (Math.floor(t / 14 + i) % 3);
        ctx.fillStyle = PALETTE.slimeOutline;
        ctx.fillRect(dripX - 1, surfaceY + 1, 3, dripH + 1);
        ctx.fillStyle = PALETTE.slimeMid;
        ctx.fillRect(dripX, surfaceY + 1, 1, dripH);
      }
    }
  }

  private drawSlimeAndEyes(
    ctx: CanvasRenderingContext2D,
    world: Readonly<WorldState>,
    art: GameArt,
    camX: number,
    camY: number,
  ): void {
    const s = world.slime;

    // Caso 1: Slime já se desfez completamente -> desenha apenas os 2 olhões caídos no chão!
    if (s.mass <= 0) {
      if (s.fallenEyes && art.eyes) {
        const ex = Math.round(s.fallenEyes.x - camX);
        const ey = Math.round(s.fallenEyes.y - 1 - camY);
        const pose = s.blinkTimer <= 0 ? 'blink' : 'panic';
        this.drawCenteredEyes(ctx, art.eyes, pose, ex, ey, s.facing);
      }
      return;
    }

    const stage = bodyStageForMass(s.mass);
    const screenX = Math.round(s.x - camX);
    const screenY = Math.round(s.y - 1 - camY);

    // Sombra elíptica discreta no chão quando está no ar
    if (!s.onGround) {
      const airH = Math.max(0, GROUND_Y - s.y);
      const shadowW = Math.max(2, Math.round((6 + stage) * Math.max(0.4, 1 - airH / 60)));
      ctx.fillStyle = PALETTE.grassDark;
      ctx.fillRect(
        Math.round(s.x - camX - shadowW / 2),
        GROUND_Y - camY,
        shadowW,
        1,
      );
    }

    let eyeWorldX = screenX;
    let eyeWorldY = screenY - 4;

    if (art.slime) {
      const tag = art.slime.tags[`stage${stage}`];
      if (tag) {
        // Quadros por estágio: 0 idle, 1 estica, 2 contrai, 3 sobe, 4 cai, 5 pousa
        let pose = 0;
        if (!s.onGround) {
          pose = s.vy < -30 ? 3 : s.vy > 40 ? 4 : 0;
        } else if (s.squashY < 0.9) {
          pose = 5;
        } else if (s.sliding) {
          pose = 1;
        } else if (Math.abs(s.vx) > 6) {
          pose = [2, 0, 1, 0][Math.floor(s.crawlDist / 5) % 4]!;
        }
        const count = tag.to - tag.from + 1;
        const frameIdx = tag.from + Math.min(pose, count - 1);
        const f = art.slime.frames[frameIdx];
        const foot = art.slime.points['pe']?.[frameIdx] ?? { x: 12, y: 21 };
        const eyeAnchor = art.slime.points['olhos']?.[frameIdx] ?? { x: 12, y: 18 };

        if (f) {
          ctx.save();
          ctx.translate(screenX, 0);
          ctx.scale(s.facing, 1);
          ctx.drawImage(art.slime.image, f.x, f.y, f.w, f.h, -foot.x, screenY - foot.y, f.w, f.h);
          ctx.restore();

          const jitterX = stage === 0 && Math.floor(world.tick / 4) % 2 === 0 ? 1 : 0;
          eyeWorldX = screenX + (eyeAnchor.x - foot.x) * s.facing + jitterX;
          eyeWorldY = screenY + (eyeAnchor.y - foot.y);
        }
      }
    } else {
      // Fallback imediato enquanto a imagem decodifica nos primeiros milissegundos
      const size = Math.max(1, stage + 2);
      ctx.fillStyle = PALETTE.slimeMid;
      ctx.fillRect(screenX - Math.floor(size / 2), screenY - size + 1, size, size);
    }

    // Escolha automática da expressão dos 2 olhos (que NUNCA encolhem!)
    if (art.eyes) {
      let eyePose = 'normal';
      if (s.blinkTimer <= 0) {
        eyePose = 'blink';
      } else if (s.happyTicks > 0) {
        eyePose = 'happy';
      } else if (stage <= 1) {
        eyePose = 'panic'; // Super zoião em pânico sobre 1-2 pixels!
      } else if (stage <= 5) {
        eyePose = 'wide'; // Zoião saltando para fora do corpo encolhendo!
      }
      this.drawCenteredEyes(ctx, art.eyes, eyePose, eyeWorldX, eyeWorldY, s.facing);
    }
  }

  private drawCenteredEyes(
    ctx: CanvasRenderingContext2D,
    eyesSpr: LoadedSprite,
    pose: string,
    cx: number,
    cy: number,
    facing: 1 | -1,
  ): void {
    const tag = eyesSpr.tags[pose] ?? eyesSpr.tags['normal'];
    if (!tag) return;
    const frameIdx = tag.from;
    const f = eyesSpr.frames[frameIdx];
    if (!f) return;
    const center = eyesSpr.points['centro']?.[frameIdx] ?? { x: 8, y: 7 };

    ctx.save();
    ctx.translate(cx, cy);
    if (facing === -1) {
      ctx.scale(-1, 1);
    }
    ctx.drawImage(eyesSpr.image, f.x, f.y, f.w, f.h, -center.x, -center.y, f.w, f.h);
    ctx.restore();
  }

  /**
   * Mostra uma pequena janela de zoom 3x no canto superior quando a slime chega em 1 pixel,
   * deixando o tema "The Last Pixel" + zoião impossível de perder!
   */
  private drawLastPixelMagnifier(
    ctx: CanvasRenderingContext2D,
    world: Readonly<WorldState>,
    camX: number,
    camY: number,
  ): void {
    const zoom = 3;
    const srcW = 20;
    const srcH = 16;
    const focusX = Math.round(world.slime.x - camX - srcW / 2);
    const focusY = Math.round(world.slime.y - camY - srcH + 3);

    const clampedSrcX = Math.max(0, Math.min(VIEW_W - srcW, focusX));
    const clampedSrcY = Math.max(0, Math.min(VIEW_H - srcH, focusY));

    const dstW = srcW * zoom;
    const dstH = srcH * zoom;
    const dstX = VIEW_W - dstW - 8;
    const dstY = 28;

    ctx.fillStyle = PALETTE.uiWoodOuter;
    ctx.fillRect(dstX - 2, dstY - 2, dstW + 4, dstH + 4);
    ctx.fillStyle = PALETTE.uiWoodInner;
    ctx.fillRect(dstX - 1, dstY - 1, dstW + 2, dstH + 2);

    ctx.drawImage(
      ctx.canvas,
      clampedSrcX,
      clampedSrcY,
      srcW,
      srcH,
      dstX,
      dstY,
      dstW,
      dstH,
    );
  }

  private drawParticles(ctx: CanvasRenderingContext2D, camX: number, camY: number): void {
    for (const p of this.particles) {
      ctx.fillStyle = p.color;
      ctx.fillRect(Math.round(p.x - camX), Math.round(p.y - camY), p.size, p.size);
    }
  }
}
