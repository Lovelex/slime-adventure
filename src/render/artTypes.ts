export interface SpriteFrameRect {
  readonly x: number;
  readonly y: number;
  readonly w: number;
  readonly h: number;
  readonly duration: number;
}

export interface Point2D {
  readonly x: number;
  readonly y: number;
}

export interface LoadedSprite {
  readonly image: HTMLImageElement;
  readonly frames: readonly SpriteFrameRect[];
  readonly tags: Readonly<Record<string, { readonly from: number; readonly to: number }>>;
  readonly points: Readonly<Record<string, readonly (Point2D | null)[]>>;
}

export interface GameArt {
  readonly slime: LoadedSprite | null;
  readonly eyes: LoadedSprite | null;
  readonly tiles: LoadedSprite | null;
  readonly props: LoadedSprite | null;
  readonly revision: number;
}

export const EMPTY_ART: GameArt = {
  slime: null,
  eyes: null,
  tiles: null,
  props: null,
  revision: 0,
};
