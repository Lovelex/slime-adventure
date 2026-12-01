/**
 * Tokens oficiais de cor do Slime Adventure.
 * Mantidos em sincronia estrita com docs/identidade-visual.md.
 */
export const PALETTE = {
  // Slime & Gosma
  slimeOutline: '#4a182c',
  slimeShadow: '#b33660',
  slimeMid: '#e85d88',
  slimeLight: '#ff94b4',
  slimeSpecular: '#ffd6e2',

  // Olhos
  eyeWhite: '#fffdf5',
  eyeOutline: '#241722',

  // Céu e Colinas do Matagal
  skyTop: '#7ec8eb',
  skyMid: '#9bd8f2',
  skyHorizon: '#bce6f7',
  cloudLight: '#fffdf5',
  cloudShadow: '#cde3ed',
  // Montanhas do fundo (paralaxe)
  mountFar: '#a9c8de',
  mountFarShade: '#8eb0cb',
  mountMid: '#7ba3bf',
  mountMidShade: '#658ca9',
  snow: '#f4f9fc',
  snowShade: '#d3e4ef',
  hillFar: '#4f876d',
  hillFarLight: '#639e82',
  hillNear: '#396b54',
  hillNearDark: '#29523f',

  // Vegetação e Solo
  bushOutline: '#193829',
  bushDark: '#26593e',
  bushMid: '#3e8746',
  bushLight: '#6ec952',
  berryRed: '#d94e5a',
  berryLight: '#ff9691',
  grassTop: '#86de59',
  grassMid: '#52b04b',
  grassDark: '#2f7038',
  dirtLight: '#a86b47',
  dirtMid: '#8a5236',
  dirtDark: '#633926',
  dirtDeep: '#45261a',
  woodLight: '#ba7d49',
  woodMid: '#8f5932',
  woodDark: '#59341d',
  stoneLight: '#b5bdb3',
  stoneMid: '#838f84',
  stoneDark: '#505c54',
  goldShrine: '#f2c641',
  goldDark: '#b57f22',

  // Molduras de Madeira e Pergaminho (UI)
  uiWoodOuter: '#382012',
  uiWoodMid: '#734425',
  uiWoodInner: '#a6693d',
  uiPaperBg: '#f2e5c4',
  uiPaperShadow: '#d9c498',
  uiInkDark: '#2b1b12',
  uiInkMuted: '#6e4e37',
} as const;
