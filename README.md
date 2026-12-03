# Black Phantom

Shooter tactique d'infiltration en vue de dessus — un jeu de Lùca & Cédric, fait avec **Godot 4.5**.

Vous êtes un mercenaire qui pille les gangs (Desperados, Syndicat, la Meute) pour le compte de la
« philanthropique » Fondation Lumen… jusqu'au choix final : honorer le serment ou trahir.

## Installation rapide

**Joueurs** : télécharger le zip (dossier [`dist/`](dist/)) :

- **Windows** : [BlackPhantom-Windows.zip](https://github.com/FireTalesHy/NoNamePhantom/raw/claude/loving-johnson-ntvlq9/dist/BlackPhantom-Windows.zip) → dézipper → lancer `BlackPhantom.exe`
  (si Windows affiche « Windows a protégé votre ordinateur » : *Informations complémentaires* → *Exécuter quand même*).
- **Linux** : [BlackPhantom-Linux.zip](https://github.com/FireTalesHy/NoNamePhantom/raw/claude/loving-johnson-ntvlq9/dist/BlackPhantom-Linux.zip) → dézipper → `./BlackPhantom.x86_64`

**Développeurs** — récupérer le projet et le lancer dans Godot 4.5 :

```bash
git clone -b claude/loving-johnson-ntvlq9 https://github.com/FireTalesHy/NoNamePhantom.git
cd NoNamePhantom/game
godot --path .        # ou ouvrir le dossier game/ dans l'éditeur Godot 4.5 puis F5
```

| Touche | Action |
|---|---|
| ZQSD / WASD | se déplacer |
| Maj | marche discrète (silencieuse, se cache derrière les couverts bas) |
| Clic gauche | tirer |
| 1 / 2 / 3 | arme principale / secondaire / couteau |
| R | recharger |
| G | grenade |
| E | interagir (ramasser, fouiller, extraire, stations du hangar) |
| F | neutraliser sans tuer (dans le dos) |
| H | pirater (caméra, générateur leurre, relais radio) |
| Échap | pause |

## Contenu

- **Hangar jouable** : armurerie, établi (silencieux et équipement), terminal (contrats, messages,
  dossiers, carrière), garage (départ en mission).
- **Cartes procédurales** générées à partir des palettes de décor de chaque gang : 3 contrats par gang,
  chaque contrat secondaire change de carte à chaque nouvelle tentative.
- IA d'infiltration : cônes de vision, jauge de détection, bruit, découverte des corps, alarme.
- Chaque équipement a autant d'inconvénients que d'avantages ; chaque mort coûte 150 $.
- Débriefing avec trajet parcouru, événements, statistiques et note (FANTÔME → BOUCHER).

## Développement

```bash
cd game
godot --headless --path . -s tests/run_tests.gd   # tests (scoring, générateur de cartes, équipement)
godot --headless --path . --export-release Web export/web/index.html
godot --headless --path . --export-release Windows export/windows/BlackPhantom.exe
godot --headless --path . --export-release Linux export/linux/BlackPhantom.x86_64
```

Les exports nécessitent les modèles d'export Godot 4.5.1. Les sprites de `game/assets/sprites/`
sont découpés des planches de concept par `tools/extract_sprites.py`.

`prototype-web/` contient le premier prototype jetable du hub (Phaser).
