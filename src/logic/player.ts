import { itemById, type Stats, type StatKey } from '../data/items';

export const MAX_GEAR = 2;

export interface PlayerState {
  money: number;
  owned: string[];
  equipped: {
    primary: string;
    secondary: string;
    melee: string;
    silencers: { primary?: string; secondary?: string };
    gear: string[];
  };
}

export type Result = { ok: true } | { ok: false; reason: string };
const fail = (reason: string): Result => ({ ok: false, reason });

export function createPlayer(): PlayerState {
  return {
    money: 1500,
    owned: ['m4', 'p9', 'knife'],
    equipped: { primary: 'm4', secondary: 'p9', melee: 'knife', silencers: {}, gear: [] },
  };
}

export function buy(s: PlayerState, id: string): Result {
  const item = itemById(id);
  if (!item) return fail('Objet inconnu');
  if (s.owned.includes(id)) return fail('Déjà possédé');
  if (s.money < item.price) return fail('Pas assez d’argent');
  s.money -= item.price;
  s.owned.push(id);
  return { ok: true };
}

/** Retire un silencieux qui n'est plus compatible avec l'arme de son emplacement. */
function dropIncompatibleSilencers(s: PlayerState): void {
  for (const w of ['primary', 'secondary'] as const) {
    const sil = s.equipped.silencers[w];
    if (sil && !itemById(sil)?.fits?.includes(s.equipped[w])) delete s.equipped.silencers[w];
  }
}

export function equip(s: PlayerState, id: string): Result {
  const item = itemById(id);
  if (!item) return fail('Objet inconnu');
  if (!s.owned.includes(id)) return fail('Non possédé');
  const e = s.equipped;
  switch (item.slot) {
    case 'primary': case 'secondary': case 'melee':
      e[item.slot] = id;
      dropIncompatibleSilencers(s);
      return { ok: true };
    case 'silencer': {
      const target = (['primary', 'secondary'] as const).find(w => item.fits?.includes(e[w]));
      if (!target) return fail('Aucune arme équipée ne l’accepte');
      for (const w of ['primary', 'secondary'] as const) if (e.silencers[w] === id) delete e.silencers[w];
      e.silencers[target] = id;
      return { ok: true };
    }
    case 'gear':
      if (e.gear.includes(id)) return { ok: true };
      if (e.gear.length >= MAX_GEAR) return fail(`Maximum ${MAX_GEAR} équipements actifs`);
      e.gear.push(id);
      return { ok: true };
  }
}

export function unequip(s: PlayerState, id: string): void {
  const e = s.equipped;
  e.gear = e.gear.filter(g => g !== id);
  for (const w of ['primary', 'secondary'] as const) if (e.silencers[w] === id) delete e.silencers[w];
}

export function isEquipped(s: PlayerState, id: string): boolean {
  const e = s.equipped;
  return e.primary === id || e.secondary === id || e.melee === id || e.gear.includes(id)
    || e.silencers.primary === id || e.silencers.secondary === id;
}

const BASE: Stats = { stealth: 50, firepower: 0, range: 0, speed: 70 };

export function computeStats(s: PlayerState): Stats {
  const e = s.equipped;
  const ids = [e.primary, e.secondary, e.melee, e.silencers.primary, e.silencers.secondary, ...e.gear];
  const out = { ...BASE };
  for (const id of ids) {
    const d = id ? itemById(id)?.delta : undefined;
    if (d) for (const k of Object.keys(d) as StatKey[]) out[k] += d[k] ?? 0;
  }
  // La puissance de feu du secondaire compte à moitié.
  const sec = itemById(e.secondary)?.delta.firepower ?? 0;
  out.firepower -= sec / 2;
  for (const k of Object.keys(out) as StatKey[]) out[k] = Math.max(0, Math.min(100, Math.round(out[k])));
  return out;
}
