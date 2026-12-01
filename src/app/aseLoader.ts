import { watchSprites, type Sprite } from 'ase-live/sprites';
import { EMPTY_ART, type GameArt, type LoadedSprite } from '../render/artTypes';

async function decodeSprite(spr: Sprite | undefined): Promise<LoadedSprite | null> {
  if (!spr) return null;
  const img = new Image();
  img.src = spr.image;
  try {
    await img.decode();
  } catch {
    return null;
  }
  return {
    image: img,
    frames: spr.frames,
    tags: spr.tags,
    points: spr.points,
  };
}

export function startArtWatcher(onArtReady: (art: GameArt) => void): void {
  let revision = 0;
  onArtReady(EMPTY_ART);

  watchSprites((all) => {
    const myRev = ++revision;
    void Promise.all([
      decodeSprite(all['slime/slime']),
      decodeSprite(all['slime/olhos']),
      decodeSprite(all['matagal/matagal-tiles']),
      decodeSprite(all['matagal/matagal-props']),
    ]).then(([slime, eyes, tiles, props]) => {
      if (myRev !== revision) return;
      onArtReady({
        slime,
        eyes,
        tiles,
        props,
        revision: myRev,
      });
    });
  });
}
