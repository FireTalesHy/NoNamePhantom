# Black Phantom — Prototype du hub (design court)

## Intention
Tester l'idée du hub jouable (hangar = menu) de Black Phantom, vite, jouable dans un navigateur
pour pouvoir le montrer à Lùca. Prototype jetable : on apprend, on ne construit pas encore le vrai jeu.

## Objectifs
- Se déplacer dans le hangar avec le mercenaire (vue de dessus, ZQSD/WASD + souris pour viser l'orientation).
- 3 postes interactifs (touche E à proximité) :
  - **Armurerie** : choisir arme principale (M4, AK, Sniper, SMG), secondaire (9mm, cal.45), couteau,
    silencieux (petit : pistolet/SMG ; gros : M4/Sniper). Chaque objet affiche avantages ET défauts
    (discrétion, dégâts, portée, bruit, poids).
  - **Établi** : quelques améliorations avec compromis (ex. bottes souples : +discrétion / -vitesse).
  - **Voiture** : carte de sélection de mission (Camp des Desperados, Repaire du Syndicat) avec
    récompense/risque affichés ; « Partir » affiche un écran « mission à venir ».
- Argent fictif de départ pour acheter/débloquer, afin de sentir la boucle de progression.
- Chargement persistant en mémoire de session (pas de sauvegarde disque).

## Non-objectifs
Pas de mission jouable, pas d'IA ennemie, pas de combat, pas de son, pas d'histoire/dialogues, pas de sauvegarde.

## Anti-objectifs
Que ça ressemble à un simple menu web : le hub doit se *parcourir* comme un lieu.

## Approches considérées
- Godot 4 : meilleure base pour le vrai jeu PC, mais plus lent à tester ici et demande une installation.
- **Phaser 3 + TypeScript (Vite) — choisi** : jouable par lien, testable automatiquement ici ; à refaire
  probablement en Godot pour le vrai jeu (accepté : on teste l'idée).
- Unity : écarté (trop lourd, non exécutable ici).

## Décisions laissées au builder (mes choix)
- Graphismes : éléments découpés grossièrement dans les planches fournies (joueur, hangar, armes) ;
  formes simples en repli quand un découpage n'est pas exploitable.
- Interface en français.
- Publication en page jouable (artefact privé) + code sur la branche du dépôt.
