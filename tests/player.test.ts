import { describe, it, expect } from 'vitest';
import { createPlayer, buy, equip, unequip, computeStats } from '../src/logic/player';

describe('player', () => {
  it('starts with M4, 9mm, knife equipped and some money', () => {
    const s = createPlayer();
    expect(s.equipped.primary).toBe('m4');
    expect(s.equipped.secondary).toBe('p9');
    expect(s.equipped.melee).toBe('knife');
    expect(s.money).toBeGreaterThan(0);
  });

  it('refuses a purchase without enough money and keeps money unchanged', () => {
    const s = createPlayer();
    s.money = 10;
    const r = buy(s, 'sniper');
    expect(r.ok).toBe(false);
    expect(s.money).toBe(10);
    expect(s.owned).not.toContain('sniper');
  });

  it('buys an item, debits money, and refuses buying it twice', () => {
    const s = createPlayer();
    const before = s.money;
    expect(buy(s, 'sil_small').ok).toBe(true);
    expect(s.owned).toContain('sil_small');
    expect(s.money).toBeLessThan(before);
    expect(buy(s, 'sil_small').ok).toBe(false);
  });

  it('refuses equipping an item not owned', () => {
    const s = createPlayer();
    expect(equip(s, 'ak').ok).toBe(false);
    expect(s.equipped.primary).toBe('m4');
  });

  it('puts the small silencer on the pistol, never on the M4', () => {
    const s = createPlayer();
    s.money = 99999;
    buy(s, 'sil_small');
    expect(equip(s, 'sil_small').ok).toBe(true);
    expect(s.equipped.silencers.secondary).toBe('sil_small');
    expect(s.equipped.silencers.primary).toBeUndefined();
  });

  it('refuses a silencer no equipped weapon accepts', () => {
    const s = createPlayer();
    s.money = 99999;
    buy(s, 'sil_large'); buy(s, 'ak'); buy(s, 'p45');
    equip(s, 'ak');
    expect(equip(s, 'sil_large').ok).toBe(false);
  });

  it('removes the large silencer when switching M4 -> AK', () => {
    const s = createPlayer();
    s.money = 99999;
    buy(s, 'sil_large'); buy(s, 'ak');
    expect(equip(s, 'sil_large').ok).toBe(true);
    expect(s.equipped.silencers.primary).toBe('sil_large');
    equip(s, 'ak');
    expect(s.equipped.silencers.primary).toBeUndefined();
  });

  it('silencer raises stealth', () => {
    const s = createPlayer();
    s.money = 99999;
    const base = computeStats(s).stealth;
    buy(s, 'sil_large'); equip(s, 'sil_large');
    expect(computeStats(s).stealth).toBeGreaterThan(base);
  });

  it('soft boots: more stealth, less speed; max 2 gear active', () => {
    const s = createPlayer();
    s.money = 99999;
    const b = computeStats(s);
    buy(s, 'boots'); equip(s, 'boots');
    const a = computeStats(s);
    expect(a.stealth).toBeGreaterThan(b.stealth);
    expect(a.speed).toBeLessThan(b.speed);
    buy(s, 'vest'); buy(s, 'hack');
    expect(equip(s, 'vest').ok).toBe(true);
    expect(equip(s, 'hack').ok).toBe(false);
    unequip(s, 'boots');
    expect(equip(s, 'hack').ok).toBe(true);
  });

  it('stats stay within 0..100', () => {
    const s = createPlayer();
    const st = computeStats(s);
    for (const v of Object.values(st)) { expect(v).toBeGreaterThanOrEqual(0); expect(v).toBeLessThanOrEqual(100); }
  });
});
