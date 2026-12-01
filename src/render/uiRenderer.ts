import {
  activeSignForWorld,
  bodyStageForMass,
  ENDINGS,
  getEndingDef,
  MAX_MASS,
  VIEW_H,
  VIEW_W,
  type EndingId,
  type WorldState,
} from '../sim';
import { PALETTE } from './palette';
import { drawPixelText, measurePixelText, wrapPixelText } from './pixelFont';

/**
 * Desenha uma placa de madeira chanfrada com miolo opcional de pergaminho.
 * Cantos retos/chanfrados de 1 px no estilo pixel art (zero CSS/blur).
 */
export function drawWoodPanel(
  ctx: CanvasRenderingContext2D,
  x: number,
  y: number,
  w: number,
  h: number,
  parchmentInside = true,
): void {
  const rx = Math.round(x);
  const ry = Math.round(y);
  const rw = Math.round(w);
  const rh = Math.round(h);

  // Sombra sólida 1px abaixo
  ctx.fillStyle = PALETTE.uiWoodOuter;
  ctx.fillRect(rx + 1, ry + 2, rw - 2, rh - 1);

  // Borda externa chanfrada de madeira escura
  ctx.fillStyle = PALETTE.uiWoodOuter;
  ctx.fillRect(rx + 1, ry, rw - 2, rh);
  ctx.fillRect(rx, ry + 1, rw, rh - 2);

  // Moldura média de madeira
  ctx.fillStyle = PALETTE.uiWoodMid;
  ctx.fillRect(rx + 1, ry + 1, rw - 2, rh - 2);

  // Fio superior iluminado da madeira
  ctx.fillStyle = PALETTE.uiWoodInner;
  ctx.fillRect(rx + 2, ry + 1, rw - 4, 1);

  if (parchmentInside && rw > 8 && rh > 8) {
    ctx.fillStyle = PALETTE.uiWoodOuter;
    ctx.fillRect(rx + 3, ry + 3, rw - 6, rh - 6);

    ctx.fillStyle = PALETTE.uiPaperShadow;
    ctx.fillRect(rx + 4, ry + 4, rw - 8, rh - 8);

    ctx.fillStyle = PALETTE.uiPaperBg;
    ctx.fillRect(rx + 4, ry + 4, rw - 8, rh - 9);
  }
}

export function drawHud(ctx: CanvasRenderingContext2D, world: Readonly<WorldState>): void {
  // 3. Balão de leitura de placa de madeira quando perto
  const sign = activeSignForWorld(world);
  if (sign) {
    const w0 = measurePixelText(sign.lines[0]).width;
    const w1 = measurePixelText(sign.lines[1]).width;
    const boxW = Math.max(w0, w1) + 16;
    const boxH = 27;
    const boxX = Math.round((VIEW_W - boxW) / 2);
    const boxY = 34;
    drawWoodPanel(ctx, boxX, boxY, boxW, boxH, true);
    drawPixelText(ctx, sign.lines[0], VIEW_W / 2, boxY + 6, PALETTE.uiInkDark, {
      align: 'center',
    });
    drawPixelText(ctx, sign.lines[1], VIEW_W / 2, boxY + 15, PALETTE.slimeShadow, {
      align: 'center',
    });
  }

  // 4. Dica discreta de controles nos primeiros segundos ou parada no spawn
  if (!world.activeEnding && world.tick < 420 && !sign) {
    const hint = '[A/D] ANDAR   [ESPACO] PULAR   [R] REINICIAR';
    const hw = measurePixelText(hint).width + 10;
    const hx = Math.round((VIEW_W - hw) / 2);
    const hy = VIEW_H - 15;
    ctx.fillStyle = PALETTE.uiWoodOuter;
    ctx.fillRect(hx, hy, hw, 11);
    drawPixelText(ctx, hint, VIEW_W / 2, hy + 2, PALETTE.uiPaperBg, {
      align: 'center',
    });
  }
}

function drawMiniEndingVignette(
  ctx: CanvasRenderingContext2D,
  endingId: EndingId,
  cx: number,
  cy: number,
): void {
  const w = 68;
  const h = 30;
  const x0 = Math.round(cx - w / 2);
  const y0 = Math.round(cy - h / 2);

  // Moldura interna da ilustração
  ctx.fillStyle = PALETTE.uiWoodOuter;
  ctx.fillRect(x0 - 1, y0 - 1, w + 2, h + 2);
  ctx.fillStyle = PALETTE.skyMid;
  ctx.fillRect(x0, y0, w, h);

  // Chão de grama na miniatura
  ctx.fillStyle = PALETTE.grassTop;
  ctx.fillRect(x0, y0 + h - 8, w, 2);
  ctx.fillStyle = PALETTE.grassMid;
  ctx.fillRect(x0, y0 + h - 6, w, 2);
  ctx.fillStyle = PALETTE.dirtMid;
  ctx.fillRect(x0, y0 + h - 4, w, 4);

  if (endingId === 'the_last_pixel') {
    // Rastro rosa vindo da esquerda até 1 único pixel + os 2 olhões caídos!
    ctx.fillStyle = PALETTE.slimeMid;
    ctx.fillRect(x0 + 4, y0 + h - 9, 24, 2);
    ctx.fillStyle = PALETTE.slimeLight;
    ctx.fillRect(x0 + 4, y0 + h - 9, 24, 1);

    // O Último Pixel isolado brilhando
    ctx.fillStyle = PALETTE.slimeOutline;
    ctx.fillRect(x0 + 33, y0 + h - 10, 3, 3);
    ctx.fillStyle = PALETTE.slimeSpecular;
    ctx.fillRect(x0 + 34, y0 + h - 9, 1, 1);

    // Os 2 olhões caídos ao lado na grama
    for (const ox of [x0 + 40, x0 + 47]) {
      const oy = y0 + h - 14;
      ctx.fillStyle = PALETTE.eyeOutline;
      ctx.fillRect(ox, oy, 5, 6);
      ctx.fillStyle = PALETTE.eyeWhite;
      ctx.fillRect(ox + 1, oy + 1, 3, 4);
      ctx.fillStyle = PALETTE.eyeOutline;
      ctx.fillRect(ox + 2, oy + 3, 1, 2);
    }
  }
}

export function drawEndingModal(
  ctx: CanvasRenderingContext2D,
  endingId: EndingId,
  unlockedEndings: ReadonlySet<EndingId>,
  wasNewUnlock: boolean,
): void {
  const def = getEndingDef(endingId);
  const cardW = 244;
  const cardH = 136;
  const cardX = Math.round((VIEW_W - cardW) / 2);
  const cardY = Math.round((VIEW_H - cardH) / 2);

  drawWoodPanel(ctx, cardX, cardY, cardW, cardH, true);

  // Faixa superior
  const badge = wasNewUnlock
    ? `NOVO FINAL #${def.number} DE ${ENDINGS.length}!`
    : `FINAL #${def.number} DE ${ENDINGS.length}`;
  drawPixelText(
    ctx,
    badge,
    VIEW_W / 2,
    cardY + 9,
    wasNewUnlock ? PALETTE.slimeShadow : PALETTE.uiInkMuted,
    { align: 'center' },
  );

  // Título em destaque 2x
  drawPixelText(ctx, def.title, VIEW_W / 2, cardY + 20, PALETTE.uiInkDark, {
    scale: 2,
    align: 'center',
    shadowColor: PALETTE.uiPaperShadow,
  });

  // Mini vinheta ilustrada do final
  drawMiniEndingVignette(ctx, endingId, VIEW_W / 2, cardY + 56);

  // Descrição curta com quebra automática
  const lines = wrapPixelText(def.subtitle, cardW - 24, 1);
  let ly = cardY + 78;
  for (const line of lines) {
    drawPixelText(ctx, line, VIEW_W / 2, ly, PALETTE.uiInkDark, { align: 'center' });
    ly += 10;
  }

  // Progresso da coleção
  drawPixelText(
    ctx,
    `COLECAO DE FINAIS: ${unlockedEndings.size} / ${ENDINGS.length}`,
    VIEW_W / 2,
    cardY + cardH - 27,
    PALETTE.bushDark,
    { align: 'center' },
  );

  // Botão de ação em madeira
  const btnW = 178;
  const btnH = 14;
  const btnX = Math.round((VIEW_W - btnW) / 2);
  const btnY = cardY + cardH - 18;
  drawWoodPanel(ctx, btnX, btnY, btnW, btnH, false);
  drawPixelText(ctx, '[ESPACO] TENTAR OUTRO FINAL', VIEW_W / 2, btnY + 4, PALETTE.uiPaperBg, {
    align: 'center',
    shadowColor: PALETTE.uiWoodOuter,
  });
}

export function drawGalleryModal(
  ctx: CanvasRenderingContext2D,
  unlockedEndings: ReadonlySet<EndingId>,
): void {
  const cardW = 256;
  const cardH = 128;
  const cardX = Math.round((VIEW_W - cardW) / 2);
  const cardY = Math.round((VIEW_H - cardH) / 2);

  drawWoodPanel(ctx, cardX, cardY, cardW, cardH, true);

  drawPixelText(
    ctx,
    `GRIMORIO DE FINAIS (${unlockedEndings.size}/${ENDINGS.length})`,
    VIEW_W / 2,
    cardY + 10,
    PALETTE.uiInkDark,
    { align: 'center' },
  );

  let rowY = cardY + 26;
  for (const def of ENDINGS) {
    const unlocked = unlockedEndings.has(def.id);
    const boxX = cardX + 10;
    const boxW = cardW - 20;
    const boxH = 38;

    ctx.fillStyle = PALETTE.uiWoodOuter;
    ctx.fillRect(boxX, rowY, boxW, boxH);
    ctx.fillStyle = unlocked ? PALETTE.uiPaperBg : PALETTE.uiPaperShadow;
    ctx.fillRect(boxX + 1, rowY + 1, boxW - 2, boxH - 2);

    const title = unlocked ? `#${def.number} - ${def.title}` : `#${def.number} - ???`;
    drawPixelText(
      ctx,
      title,
      boxX + 6,
      rowY + 5,
      unlocked ? PALETTE.slimeShadow : PALETTE.uiInkMuted,
    );

    const desc = unlocked ? def.subtitle : `PISTA: ${def.hint}`;
    const wrapped = wrapPixelText(desc, boxW - 12, 1);
    let dy = rowY + 16;
    for (const line of wrapped.slice(0, 2)) {
      drawPixelText(ctx, line, boxX + 6, dy, PALETTE.uiInkDark);
      dy += 9;
    }

    rowY += boxH + 6;
  }

  drawPixelText(ctx, '[TAB] OU [ESC] FECHAR', VIEW_W / 2, cardY + cardH - 13, PALETTE.uiInkMuted, {
    align: 'center',
  });
}
