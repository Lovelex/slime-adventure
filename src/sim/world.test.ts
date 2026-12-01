import { describe, expect, it } from 'vitest';
import {
  bodyStageForMass,
  countGoo,
  createWorld,
  EMPTY_INPUT,
  MAX_MASS,
  STRIP_W,
  step,
} from './index';

describe('Slime Adventure — simulação pura', () => {
  it('mantém a invariante massa + gosmaNoChao === MAX_MASS ao ir e voltar limpando o chão', () => {
    const world = createWorld();
    expect(world.slime.mass).toBe(MAX_MASS);
    expect(countGoo(world)).toBe(0);

    // Anda para a direita por 180 ticks (~3s), deixando rastro de gosma e encolhendo
    for (let i = 0; i < 180; i++) {
      step(world, { left: false, right: true, jump: false });
      expect(world.slime.mass + countGoo(world)).toBe(MAX_MASS);
    }

    const shrunkMass = world.slime.mass;
    const gooLeftOnFloor = countGoo(world);
    expect(shrunkMass).toBeLessThan(MAX_MASS - 15);
    expect(gooLeftOnFloor).toBeGreaterThan(15);

    // Volta para a esquerda até a faixa inicial (strip 8: 64..71 px). Solta o direcional
    // antes porque a gelatina escorrega ~12 px até parar.
    for (let i = 0; i < 320; i++) {
      const shouldMoveLeft = world.slime.x > 80;
      step(world, { left: shouldMoveLeft, right: false, jump: false });
      expect(world.slime.mass + countGoo(world)).toBe(MAX_MASS);
    }

    expect(world.slime.mass).toBe(MAX_MASS);
    expect(countGoo(world)).toBe(0);
    expect(bodyStageForMass(world.slime.mass)).toBe(8);
  });

  it('anda reto para a direita até 1 pixel (stage0) e dispara o Final #1 "The Last Pixel"', () => {
    const world = createWorld();
    let sawStageZero = false;
    let sawEnteredLastPixelEvent = false;

    for (let i = 0; i < 900 && !world.activeEnding; i++) {
      step(world, { left: false, right: true, jump: false });
      expect(world.slime.mass + countGoo(world)).toBe(MAX_MASS);

      if (bodyStageForMass(world.slime.mass) === 0) {
        sawStageZero = true;
      }
      for (const ev of world.events) {
        if (ev.kind === 'entered_last_pixel') sawEnteredLastPixelEvent = true;
      }
    }

    expect(sawStageZero).toBe(true);
    expect(sawEnteredLastPixelEvent).toBe(true);
    expect(world.slime.mass).toBe(0);
    expect(countGoo(world)).toBe(MAX_MASS);
    expect(world.slime.fallenEyes).not.toBeNull();
    expect(world.activeEnding).toBe('the_last_pixel');
  });

  it('permite recuar viva mesmo depois de chegar exatamente a 1 pixel', () => {
    const world = createWorld();

    while (world.slime.mass > 1) {
      step(world, { left: false, right: true, jump: false });
    }
    expect(world.slime.mass).toBe(1);
    expect(bodyStageForMass(world.slime.mass)).toBe(0);

    // Dá alguns ticks para a direita ainda dentro da margem de 1px e depois volta para a esquerda
    for (let i = 0; i < 10; i++) {
      step(world, { left: false, right: true, jump: false });
    }
    expect(world.slime.mass).toBe(1);

    for (let i = 0; i < 60; i++) {
      step(world, { left: true, right: false, jump: false });
      expect(world.slime.mass + countGoo(world)).toBe(MAX_MASS);
    }

    expect(world.slime.mass).toBeGreaterThan(1);
    expect(world.activeEnding).toBeNull();
  });

  it('pulando também deixa rastro, sem buracos', () => {
    const world = createWorld();
    for (let i = 0; i < 200; i++) {
      step(world, { left: false, right: true, jump: i % 12 < 8 });
      expect(world.slime.mass + countGoo(world)).toBe(MAX_MASS);
    }
    const first = world.goo.indexOf(true);
    const last = world.goo.lastIndexOf(true);
    expect(last - first + 1).toBe(countGoo(world));
    expect(countGoo(world)).toBeGreaterThan(15);
  });

  it('pular por cima do rastro recolhe a gosma e não abre atalho para ir mais longe', () => {
    const world = createWorld();
    for (let i = 0; i < 150; i++) step(world, { left: false, right: true, jump: false });
    const massBefore = world.slime.mass;
    const farthestBefore = world.slime.x;

    // Pula para trás por cima do rastro
    for (let i = 0; i < 40; i++) step(world, { left: true, right: false, jump: i < 20 });
    expect(world.slime.mass).toBeGreaterThan(massBefore);

    // O rastro continua sem buracos depois do pulo
    const first = world.goo.indexOf(true);
    const last = world.goo.lastIndexOf(true);
    expect(last - first + 1).toBe(countGoo(world));

    // Seguir até o fim: não passa de MAX_MASS faixas além do ponto de partida
    for (let i = 0; i < 1200 && !world.activeEnding; i++) {
      step(world, { left: false, right: true, jump: false });
    }
    expect(world.activeEnding).toBe('the_last_pixel');
    expect(world.slime.x).toBeGreaterThan(farthestBefore);
    expect(world.slime.x).toBeLessThan(68 + (MAX_MASS + 4) * STRIP_W);
  });

  it('não perde massa parada no lugar', () => {
    const world = createWorld();
    for (let i = 0; i < 120; i++) {
      step(world, EMPTY_INPUT);
    }
    expect(world.slime.mass).toBe(MAX_MASS);
    expect(countGoo(world)).toBe(0);
  });
});
