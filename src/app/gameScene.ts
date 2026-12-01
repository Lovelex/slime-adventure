import Phaser from 'phaser';
import { EMPTY_ART, type GameArt } from '../render/artTypes';
import { WorldRenderer } from '../render/worldRenderer';
import {
  createWorld,
  DT,
  step,
  VIEW_H,
  VIEW_W,
  type EndingId,
  type InputFrame,
  type WorldState,
} from '../sim';
import { SfxSynth } from './sfx';
import { loadUnlockedEndings, saveUnlockedEndings } from './storage';

interface KeyState {
  left: boolean;
  right: boolean;
  jump: boolean;
}

export class GameScene extends Phaser.Scene {
  private world: WorldState = createWorld();
  private art: GameArt = EMPTY_ART;
  private readonly rendererWorld = new WorldRenderer();
  private readonly sfx = new SfxSynth();
  private unlockedEndings: Set<EndingId> = new Set();
  private wasNewUnlock = false;
  private galleryOpen = false;

  private canvasTex: Phaser.Textures.CanvasTexture | null = null;
  private screenImage: Phaser.GameObjects.Image | null = null;
  private accumulator = 0;

  private readonly keys: KeyState = {
    left: false,
    right: false,
    jump: false,
  };

  constructor() {
    super('GameScene');
  }

  setArt(art: GameArt): void {
    this.art = art;
  }

  getDebugSnapshot(): {
    readonly tick: number;
    readonly x: number;
    readonly y: number;
    readonly mass: number;
    readonly activeEnding: EndingId | null;
    readonly unlockedCount: number;
    readonly artRevision: number;
  } {
    return {
      tick: this.world.tick,
      x: Math.round(this.world.slime.x * 10) / 10,
      y: Math.round(this.world.slime.y * 10) / 10,
      mass: this.world.slime.mass,
      activeEnding: this.world.activeEnding,
      unlockedCount: this.unlockedEndings.size,
      artRevision: this.art.revision,
    };
  }

  create(): void {
    this.unlockedEndings = loadUnlockedEndings();

    if (this.textures.exists('viewport')) {
      this.textures.remove('viewport');
    }
    this.canvasTex = this.textures.createCanvas('viewport', VIEW_W, VIEW_H);
    this.screenImage = this.add.image(0, 0, 'viewport').setOrigin(0, 0);

    this.setupKeyboard();
    this.paintViewport();
  }

  private setupKeyboard(): void {
    const onKeyDown = (e: KeyboardEvent): void => {
      this.sfx.unlock();

      if (e.code === 'Tab' || e.code === 'KeyG') {
        e.preventDefault();
        if (!this.world.activeEnding) {
          this.galleryOpen = !this.galleryOpen;
          this.sfx.playUiClick();
        }
        return;
      }

      if (e.code === 'Escape' && this.galleryOpen) {
        e.preventDefault();
        this.galleryOpen = false;
        this.sfx.playUiClick();
        return;
      }

      if (e.code === 'KeyR') {
        if (!e.repeat) {
          this.restartRun();
        }
        return;
      }

      if (
        this.world.activeEnding &&
        !e.repeat &&
        (e.code === 'Space' || e.code === 'Enter')
      ) {
        e.preventDefault();
        this.restartRun();
        return;
      }

      if (e.code === 'ArrowLeft' || e.code === 'KeyA') {
        this.keys.left = true;
      } else if (e.code === 'ArrowRight' || e.code === 'KeyD') {
        this.keys.right = true;
      } else if (e.code === 'Space' || e.code === 'ArrowUp' || e.code === 'KeyW') {
        e.preventDefault();
        this.keys.jump = true;
      }
    };

    const onKeyUp = (e: KeyboardEvent): void => {
      if (e.code === 'ArrowLeft' || e.code === 'KeyA') {
        this.keys.left = false;
      } else if (e.code === 'ArrowRight' || e.code === 'KeyD') {
        this.keys.right = false;
      } else if (e.code === 'Space' || e.code === 'ArrowUp' || e.code === 'KeyW') {
        this.keys.jump = false;
      }
    };

    const onBlur = (): void => {
      this.keys.left = false;
      this.keys.right = false;
      this.keys.jump = false;
    };

    window.addEventListener('keydown', onKeyDown);
    window.addEventListener('keyup', onKeyUp);
    window.addEventListener('blur', onBlur);
    window.addEventListener('pointerdown', () => this.sfx.unlock(), { passive: true });
  }

  restartRun(): void {
    this.world = createWorld();
    this.wasNewUnlock = false;
    this.galleryOpen = false;
    this.rendererWorld.resetCamera();
    this.sfx.playRestart();
  }

  private readGamepadOrKeys(): InputFrame {
    let padLeft = false;
    let padRight = false;
    let padJump = false;

    const pads = navigator.getGamepads ? navigator.getGamepads() : [];
    for (const pad of pads) {
      if (!pad) continue;
      const axisX = pad.axes[0] ?? 0;
      if (axisX < -0.35 || pad.buttons[14]?.pressed) padLeft = true;
      if (axisX > 0.35 || pad.buttons[15]?.pressed) padRight = true;
      if (pad.buttons[0]?.pressed || pad.buttons[1]?.pressed) padJump = true;
    }

    return {
      left: this.keys.left || padLeft,
      right: this.keys.right || padRight,
      jump: this.keys.jump || padJump,
    };
  }

  override update(_time: number, deltaMs: number): void {
    const clampedSec = Math.min(0.1, Math.max(0, deltaMs / 1000));
    this.accumulator += clampedSec;

    const input = this.galleryOpen
      ? { left: false, right: false, jump: false }
      : this.readGamepadOrKeys();

    while (this.accumulator >= DT) {
      this.accumulator -= DT;
      step(this.world, input);

      for (const ev of this.world.events) {
        if (ev.kind === 'ending_unlocked') {
          this.wasNewUnlock = !this.unlockedEndings.has(ev.id);
          if (this.wasNewUnlock) {
            this.unlockedEndings.add(ev.id);
            saveUnlockedEndings(this.unlockedEndings);
          }
        }
      }

      this.rendererWorld.consumeEvents(this.world.events, this.world.tick);
      this.rendererWorld.stepVisuals();
      this.sfx.playFromSimEvents(this.world.events);
    }

    this.paintViewport();
  }

  private paintViewport(): void {
    if (!this.canvasTex || !this.screenImage) return;
    const ctx = this.canvasTex.context;
    this.rendererWorld.render(ctx, this.world, this.art, {
      unlockedEndings: this.unlockedEndings,
      wasNewUnlock: this.wasNewUnlock,
      galleryOpen: this.galleryOpen,
    });
    this.canvasTex.refresh();
  }
}
