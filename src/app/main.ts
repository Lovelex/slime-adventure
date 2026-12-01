import Phaser from 'phaser';
import { VIEW_H, VIEW_W } from '../sim';
import { startArtWatcher } from './aseLoader';
import { GameScene } from './gameScene';

const scene = new GameScene();

function fitViewportBox(): void {
  const box = document.getElementById('game');
  if (!box) return;

  const availW = Math.max(VIEW_W, window.innerWidth);
  const availH = Math.max(VIEW_H, window.innerHeight);

  // Prioriza escala inteira (Nearest-Neighbor perfeito); usa ajuste proporcional apenas se a janela for minúscula
  const intScale = Math.floor(Math.min(availW / VIEW_W, availH / VIEW_H));
  const scale = intScale >= 1 ? intScale : Math.min(availW / VIEW_W, availH / VIEW_H);

  box.style.width = `${Math.round(VIEW_W * scale)}px`;
  box.style.height = `${Math.round(VIEW_H * scale)}px`;
}

fitViewportBox();
window.addEventListener('resize', fitViewportBox);

startArtWatcher((art) => {
  scene.setArt(art);
});

const game = new Phaser.Game({
  type: Phaser.WEBGL,
  parent: 'game',
  width: VIEW_W,
  height: VIEW_H,
  pixelArt: true,
  roundPixels: true,
  antialias: false,
  backgroundColor: '#192b22',
  scale: {
    mode: Phaser.Scale.NONE,
    zoom: 1,
  },
  scene: [scene],
});

declare global {
  interface Window {
    __SLIME_GAME__?: Phaser.Game;
    __SLIME_SCENE__?: GameScene;
  }
}

window.__SLIME_GAME__ = game;
window.__SLIME_SCENE__ = scene;
