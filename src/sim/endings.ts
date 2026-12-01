export type EndingId = 'the_last_pixel';

export interface EndingDef {
  readonly id: EndingId;
  readonly number: number;
  readonly title: string;
  readonly subtitle: string;
  readonly hint: string;
}

export const ENDINGS: readonly EndingDef[] = [
  {
    id: 'the_last_pixel',
    number: 1,
    title: 'THE LAST PIXEL',
    subtitle: 'Voce andou ate sobrar um unico pixel... e deixou ele no chao tambem.',
    hint: 'Ande reto para a direita sem economizar gosma.',
  },
] as const;

export function getEndingDef(id: EndingId): EndingDef {
  for (const def of ENDINGS) {
    if (def.id === id) return def;
  }
  return ENDINGS[0]!;
}
