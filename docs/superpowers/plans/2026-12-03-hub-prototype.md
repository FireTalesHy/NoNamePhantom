# Prototype du hub — Plan d'implémentation

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Hub de hangar jouable dans le navigateur (déplacement + armurerie + établi + voiture/carte).
**Architecture:** Logique pure (données + état du joueur) testée avec Vitest ; une scène Phaser pour le hangar ; panneaux d'interface en DOM superposé. Sprites découpés dans les planches par un script Python.
**Tech Stack:** Vite, TypeScript, Phaser 3, Vitest, Playwright (vérification), Pillow (découpe).
**Spec:** `docs/superpowers/specs/2026-12-03-hub-prototype-design.md`

## Global Constraints
- Textes en français. Chaque objet affiche au moins un avantage et un défaut.
- Aucune sauvegarde disque. Pas de mission jouable.
- Build statique unique (`dist/`) publiable en page.

## Review Focus
- Acheter sans assez d'argent → refusé, argent inchangé.
- Équiper un silencieux incompatible avec l'arme → refusé ; changer d'arme retire un silencieux devenu incompatible.
- Équiper un objet non possédé → refusé.
- Ouvrir un panneau bloque le déplacement ; Échap le ferme.
- Joueur ne sort pas du hangar ni ne traverse les postes.

### Task 1: Données et logique d'équipement
**Files:** `src/data/items.ts`, `src/logic/player.ts`, `tests/player.test.ts`
**Produces:** `ITEMS: Item[]`, `UPGRADES: Upgrade[]`, `MISSIONS: Mission[]`;
`createPlayer(): PlayerState`; `buy(s, id): Result`; `equip(s, id): Result`; `computeStats(s): Stats`
(`Result = {ok: true} | {ok: false, reason: string}`; `Stats = {stealth, firepower, range, speed}` 0–100).
- [ ] Tests : achat refusé si argent insuffisant ; silencieux petit refusé sur M4 ; changement M4→AK retire le gros silencieux ; équiper non possédé refusé ; bottes souples : stealth↑ speed↓.
- [ ] Implémenter, tests verts, commit.

### Task 2: Découpe des sprites
**Files:** `tools/extract_sprites.py`, `public/assets/*.png`
- [ ] Script : recadrages fixes + détourage du fond clair → PNG transparents (joueur, voiture, armes, établi).
- [ ] Vérifier visuellement, commit.

### Task 3: Scène du hangar
**Files:** `index.html`, `src/main.ts`, `src/scenes/HubScene.ts`
- [ ] Sol, murs, 3 postes avec collisions, joueur ZQSD/WASD orienté vers la souris, invite « [E] … » à proximité.
- [ ] Vérif Playwright : déplacement, invite affichée, commit.

### Task 4: Panneaux (armurerie, établi, carte)
**Files:** `src/ui/panels.ts`, `src/ui/panels.css`
- [ ] Panneaux DOM branchés sur `buy/equip/computeStats` ; carte avec 2 missions et écran « Mission à venir » ; Échap ferme ; HUD argent + stats.
- [ ] Vérif Playwright (captures), build, commit, publication.
