import { ITEMS, UPGRADES, MISSIONS, itemById, type Item, type Mission, type StatKey } from '../data/items';
import { buy, equip, unequip, isEquipped, computeStats, MAX_GEAR, type PlayerState } from '../logic/player';

export type PanelKind = 'armory' | 'workbench' | 'car';

const STAT_LABELS: Record<StatKey, string> = {
  stealth: 'Discrétion', firepower: 'Puissance de feu', range: 'Portée', speed: 'Mobilité',
};
const SLOT_LABELS: Record<string, string> = {
  primary: 'Arme principale', secondary: 'Arme secondaire', melee: 'Corps à corps', silencer: 'Silencieux', gear: 'Équipement',
};

const root = () => document.getElementById('panel-root')!;
let open = false;
let closeCb: (() => void) | null = null;
let message = '';

export const isPanelOpen = (): boolean => open;

document.addEventListener('keydown', e => { if (e.key === 'Escape' && open) closePanel(); });

function closePanel(): void {
  open = false;
  root().innerHTML = '';
  closeCb?.();
  closeCb = null;
}

const money = (n: number) => `${n.toLocaleString('fr-FR')} $`;

function statBars(state: PlayerState): string {
  const st = computeStats(state);
  return (Object.keys(STAT_LABELS) as StatKey[]).map(k => `
    <div class="stat"><span>${STAT_LABELS[k]}</span>
      <div class="bar"><div class="fill ${k}" style="width:${st[k]}%"></div></div><b>${st[k]}</b></div>`).join('');
}

function loadoutSummary(state: PlayerState): string {
  const e = state.equipped;
  const name = (id?: string) => (id ? itemById(id)?.name ?? '—' : '—');
  const sil = (w: 'primary' | 'secondary') => (e.silencers[w] ? ` <em>+ ${name(e.silencers[w])}</em>` : '');
  return `
    <ul class="loadout">
      <li><span>Principale</span>${name(e.primary)}${sil('primary')}</li>
      <li><span>Secondaire</span>${name(e.secondary)}${sil('secondary')}</li>
      <li><span>Corps à corps</span>${name(e.melee)}</li>
      <li><span>Équipement</span>${e.gear.map(name).join(', ') || '—'}</li>
    </ul>`;
}

export function renderHud(state: PlayerState): void {
  document.getElementById('hud')!.innerHTML = `
    <div class="hud-money">${money(state.money)}</div>
    ${statBars(state)}
    <div class="hud-help">ZQSD / WASD : se déplacer · Souris : viser · Maj : marcher discrètement · E : interagir</div>`;
}

function deltas(item: Item): string {
  return (Object.keys(item.delta) as StatKey[]).map(k => {
    const v = item.delta[k] ?? 0;
    return `<span class="delta ${v >= 0 ? 'up' : 'down'}">${STAT_LABELS[k]} ${v > 0 ? '+' : ''}${v}</span>`;
  }).join('');
}

function itemCard(item: Item, state: PlayerState): string {
  const owned = state.owned.includes(item.id);
  const equipped = isEquipped(state, item.id);
  let action: string;
  if (!owned) {
    const can = state.money >= item.price;
    action = `<button data-action="buy" data-id="${item.id}" ${can ? '' : 'disabled'}>Acheter · ${money(item.price)}</button>`;
  } else if (equipped && (item.slot === 'gear' || item.slot === 'silencer')) {
    action = `<button class="secondary" data-action="unequip" data-id="${item.id}">Retirer</button>`;
  } else if (equipped) {
    action = `<button disabled class="equipped">Équipé</button>`;
  } else {
    action = `<button data-action="equip" data-id="${item.id}">Équiper</button>`;
  }
  const fits = item.fits ? `<div class="fits">Compatible : ${item.fits.map(f => itemById(f)?.name).join(', ')}</div>` : '';
  return `
    <div class="card ${equipped ? 'is-equipped' : ''} ${owned ? '' : 'locked'}">
      ${item.icon ? `<div class="icon"><img src="assets/${item.icon}.png" alt=""></div>` : ''}
      <div class="card-body">
        <h4>${item.name}</h4>
        <div class="deltas">${deltas(item)}</div>
        <ul class="pros">${item.pros.map(p => `<li>${p}</li>`).join('')}</ul>
        <ul class="cons">${item.cons.map(c => `<li>${c}</li>`).join('')}</ul>
        ${fits}
      </div>
      <div class="card-action">${action}</div>
    </div>`;
}

function shell(title: string, subtitle: string, body: string, state: PlayerState): string {
  return `
    <div class="overlay">
      <div class="panel">
        <header>
          <div><h2>${title}</h2><p>${subtitle}</p></div>
          <div class="panel-money">${money(state.money)}</div>
          <button class="close" data-action="close" title="Fermer (Échap)">✕</button>
        </header>
        ${message ? `<div class="message">${message}</div>` : ''}
        <div class="panel-content">${body}</div>
      </div>
    </div>`;
}

function armoryBody(state: PlayerState): string {
  const groups = ['primary', 'secondary', 'melee', 'silencer'] as const;
  const lists = groups.map(g => `
    <h3>${SLOT_LABELS[g]}</h3>
    <div class="grid">${ITEMS.filter(i => i.slot === g).map(i => itemCard(i, state)).join('')}</div>`).join('');
  return `<div class="cols"><div class="main">${lists}</div><aside>${sideInfo(state)}</aside></div>`;
}

function workbenchBody(state: PlayerState): string {
  return `<div class="cols"><div class="main">
      <h3>Améliorations · ${state.equipped.gear.length}/${MAX_GEAR} actives</h3>
      <p class="hint">Chaque amélioration a un prix : rien n'est gratuit sur le terrain.</p>
      <div class="grid">${UPGRADES.map(i => itemCard(i, state)).join('')}</div>
    </div><aside>${sideInfo(state)}</aside></div>`;
}

function sideInfo(state: PlayerState): string {
  return `<h3>Chargement</h3>${loadoutSummary(state)}<h3>Profil</h3><div class="stats">${statBars(state)}</div>`;
}

let selectedMission: string | null = null;
let departed: string | null = null;

const RECOMMENDED: Record<string, Partial<Record<StatKey, number>>> = {
  desperados: { stealth: 45, firepower: 40 },
  syndicat: { stealth: 65, range: 40 },
};

function missionCard(m: Mission): string {
  return `
    <button class="mission ${selectedMission === m.id ? 'selected' : ''}" data-action="select" data-id="${m.id}">
      <img src="assets/mission_${m.id}.png" alt="">
      <div class="mission-info">
        <h4>${m.name}</h4><small>${m.faction}</small>
        <div class="risk">Risque ${'◆'.repeat(m.risk)}${'◇'.repeat(3 - m.risk)}</div>
      </div>
    </button>`;
}

function carBody(state: PlayerState): string {
  if (departed) {
    const m = MISSIONS.find(x => x.id === departed)!;
    return `
      <div class="depart">
        <img src="assets/mission_${m.id}.png" alt="">
        <h3>En route vers : ${m.name}</h3>
        <p>La mission jouable arrive dans le prochain prototype.</p>
        ${loadoutSummary(state)}
        <button data-action="back">Retour au hangar</button>
      </div>`;
  }
  const m = MISSIONS.find(x => x.id === selectedMission);
  const st = computeStats(state);
  const detail = m ? `
    <div class="mission-detail">
      <h3>${m.name}</h3>
      <p>${m.description}</p>
      <ul class="rewards">
        <li>Récompense de base <b>${money(m.reward)}</b></li>
        <li>Bonus si personne ne vous repère <b>+${money(m.stealthBonus)}</b></li>
        <li>Pénalité par mort provoquée <b>−150 $</b></li>
      </ul>
      <h4>Profil conseillé</h4>
      ${(Object.entries(RECOMMENDED[m.id]) as [StatKey, number][]).map(([k, v]) => `
        <div class="req ${st[k] >= v ? 'ok' : 'ko'}">${STAT_LABELS[k]} : ${st[k]} / ${v} conseillé</div>`).join('')}
      <button data-action="depart" data-id="${m.id}">Partir</button>
    </div>` : '<div class="mission-detail empty">Choisissez une cible sur la carte.</div>';
  return `<div class="cols"><div class="main"><div class="missions">${MISSIONS.map(missionCard).join('')}</div></div><aside>${detail}</aside></div>`;
}

function render(kind: PanelKind, state: PlayerState): void {
  const html = kind === 'armory'
    ? shell('Armurerie', 'Achetez et équipez vos armes. Le silence a un coût.', armoryBody(state), state)
    : kind === 'workbench'
      ? shell('Établi', `Améliorations d'équipement (${MAX_GEAR} actives au maximum).`, workbenchBody(state), state)
      : shell('Voiture', 'Choisissez la prochaine cible.', carBody(state), state);
  root().innerHTML = html;
  renderHud(state);
}

export function openPanel(kind: PanelKind, state: PlayerState, onClose: () => void): void {
  open = true;
  closeCb = onClose;
  message = '';
  departed = null;
  render(kind, state);
  root().onclick = (ev) => {
    const btn = (ev.target as HTMLElement).closest('[data-action]') as HTMLElement | null;
    if (!btn) {
      if ((ev.target as HTMLElement).classList.contains('overlay')) closePanel();
      return;
    }
    const id = btn.dataset.id!;
    message = '';
    switch (btn.dataset.action) {
      case 'close': case 'back': closePanel(); return;
      case 'buy': { const r = buy(state, id); message = r.ok ? `${itemById(id)?.name} acheté.` : r.reason; break; }
      case 'equip': { const r = equip(state, id); if (!r.ok) message = r.reason; break; }
      case 'unequip': unequip(state, id); break;
      case 'select': selectedMission = id; break;
      case 'depart': departed = id; break;
    }
    render(kind, state);
  };
}

export function showIntro(): void {
  open = true;
  root().innerHTML = `
    <div class="overlay intro">
      <div class="panel intro-panel">
        <h1>BLACK PHANTOM</h1>
        <p class="tag">Prototype du hub</p>
        <p>Votre hangar. Préparez-vous avant de partir piller les gangs.</p>
        <ul>
          <li><b>ZQSD / WASD</b> se déplacer · <b>Souris</b> viser · <b>Maj</b> marcher discrètement</li>
          <li><b>E</b> près d'un poste : <b>Armurerie</b>, <b>Établi</b>, <b>Voiture</b></li>
          <li><b>Échap</b> fermer un menu</li>
        </ul>
        <button data-action="close">Entrer dans le hangar</button>
      </div>
    </div>`;
  root().onclick = (ev) => {
    if ((ev.target as HTMLElement).closest('[data-action="close"]')) closePanel();
  };
}
