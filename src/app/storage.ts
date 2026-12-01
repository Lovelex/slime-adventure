import { ENDINGS, type EndingId } from '../sim';

const STORAGE_KEY = 'slime-adventure:endings:v1';

const VALID_IDS = new Set<string>(ENDINGS.map((e) => e.id));

export function loadUnlockedEndings(): Set<EndingId> {
  const result = new Set<EndingId>();
  try {
    const raw = window.localStorage.getItem(STORAGE_KEY);
    if (!raw) return result;
    const parsed: unknown = JSON.parse(raw);
    if (Array.isArray(parsed)) {
      for (const item of parsed) {
        if (typeof item === 'string' && VALID_IDS.has(item)) {
          result.add(item as EndingId);
        }
      }
    }
  } catch {
    // Ambiente sem localStorage (modo restrito/headless): segue em memória
  }
  return result;
}

export function saveUnlockedEndings(unlocked: ReadonlySet<EndingId>): void {
  try {
    window.localStorage.setItem(STORAGE_KEY, JSON.stringify([...unlocked]));
  } catch {
    // Ignora falha de armazenamento
  }
}
