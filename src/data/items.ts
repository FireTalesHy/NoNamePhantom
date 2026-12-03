export type Slot = 'primary' | 'secondary' | 'melee' | 'silencer' | 'gear';
export type StatKey = 'stealth' | 'firepower' | 'range' | 'speed';
export type Stats = Record<StatKey, number>;

export interface Item {
  id: string;
  name: string;
  slot: Slot;
  price: number;
  delta: Partial<Stats>;
  pros: string[];
  cons: string[];
  icon?: string;
  /** Pour les silencieux : armes acceptées. */
  fits?: string[];
}

export const ITEMS: Item[] = [
  { id: 'm4', name: "Fusil d'assaut M4", slot: 'primary', price: 0, icon: 'w_m4',
    delta: { firepower: 55, range: 55, speed: -8, stealth: -15 },
    pros: ['Précis à moyenne distance', 'Accepte le gros silencieux'], cons: ['Bruyant sans silencieux', 'Encombrant'] },
  { id: 'ak', name: "Fusil d'assaut AK", slot: 'primary', price: 900, icon: 'w_ak',
    delta: { firepower: 70, range: 45, speed: -10, stealth: -25 },
    pros: ['Gros dégâts', 'Munitions récupérables chez les gangs'], cons: ['Aucun silencieux possible', 'Recul fort'] },
  { id: 'sniper', name: 'Fusil de précision', slot: 'primary', price: 1600, icon: 'w_sniper',
    delta: { firepower: 85, range: 95, speed: -18, stealth: -20 },
    pros: ['Élimine à très longue portée', 'Accepte le gros silencieux'], cons: ['Lent à recharger', 'Inutile au corps à corps', 'Lourd'] },
  { id: 'smg', name: 'Mitraillette', slot: 'primary', price: 700, icon: 'w_smg',
    delta: { firepower: 45, range: 25, speed: -3, stealth: -12 },
    pros: ['Légère et compacte', 'Accepte le petit silencieux'], cons: ['Courte portée', 'Vide son chargeur vite'] },
  { id: 'p9', name: 'Pistolet 9mm', slot: 'secondary', price: 0, icon: 'w_p9',
    delta: { firepower: 15, range: 15, stealth: -3 },
    pros: ['Léger', 'Accepte le petit silencieux'], cons: ['Faibles dégâts'] },
  { id: 'p45', name: 'Pistolet cal. 45', slot: 'secondary', price: 450, icon: 'w_p45',
    delta: { firepower: 28, range: 18, speed: -2, stealth: -6 },
    pros: ['Arrête net une cible', 'Accepte le petit silencieux'], cons: ['Chargeur réduit', 'Plus lourd'] },
  { id: 'knife', name: 'Couteau', slot: 'melee', price: 0, icon: 'w_knife',
    delta: { stealth: 5 },
    pros: ['Silencieux total', 'Élimination au contact'], cons: ['Il faut approcher la cible'] },
  { id: 'sil_small', name: 'Petit silencieux', slot: 'silencer', price: 350, icon: 'w_sil_small',
    fits: ['p9', 'p45', 'smg'], delta: { stealth: 15, firepower: -4, range: -4 },
    pros: ['Tirs presque inaudibles'], cons: ['Dégâts et portée réduits'] },
  { id: 'sil_large', name: 'Gros silencieux', slot: 'silencer', price: 600, icon: 'w_sil_large',
    fits: ['m4', 'sniper'], delta: { stealth: 22, firepower: -6, range: -8, speed: -3 },
    pros: ['Fusil discret'], cons: ['Moins de portée', 'Alourdit l’arme'] },
];

export const UPGRADES: Item[] = [
  { id: 'boots', name: 'Bottes souples', slot: 'gear', price: 300,
    delta: { stealth: 15, speed: -10 }, pros: ['Pas presque silencieux'], cons: ['Déplacement plus lent'] },
  { id: 'vest', name: 'Gilet pare-balles', slot: 'gear', price: 500,
    delta: { firepower: 10, stealth: -10, speed: -12 }, pros: ['Encaisse plus de balles'], cons: ['Bruyant et lourd'] },
  { id: 'hack', name: 'Kit de piratage', slot: 'gear', price: 650,
    delta: { stealth: 12, firepower: -5, speed: -3 }, pros: ['Pirate caméras et radios pour distraire'], cons: ['Sac plus lourd', 'Moins de munitions emportées'] },
  { id: 'camo', name: 'Tenue de camouflage', slot: 'gear', price: 400,
    delta: { stealth: 10, speed: -4 }, pros: ['Plus difficile à repérer à distance'], cons: ['Ralentit légèrement'] },
  { id: 'stims', name: 'Stimulants', slot: 'gear', price: 350,
    delta: { speed: 15, stealth: -8 }, pros: ['Course plus rapide'], cons: ['Respiration bruyante'] },
];

export const ALL_ITEMS: Item[] = [...ITEMS, ...UPGRADES];
export const itemById = (id: string): Item | undefined => ALL_ITEMS.find(i => i.id === id);

export interface Mission {
  id: string;
  name: string;
  faction: string;
  description: string;
  risk: 1 | 2 | 3;
  reward: number;
  stealthBonus: number;
}

export const MISSIONS: Mission[] = [
  { id: 'desperados', name: 'Camp des Desperados', faction: 'Cartel & motards',
    description: "Un camp de tôle dans le désert. Des caisses de « toxines » attendent dans le garage d'El Jefe.",
    risk: 2, reward: 1200, stealthBonus: 600 },
  { id: 'syndicat', name: 'Repaire du Syndicat', faction: 'Mafia industrielle',
    description: 'Un entrepôt de briques sous caméras. Le Parrain garde des documents dans le bureau.',
    risk: 3, reward: 2000, stealthBonus: 1000 },
];
