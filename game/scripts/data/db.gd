class_name DB
## Données statiques du jeu : armes, équipements, ennemis, gangs, campagne.

const STAT_LABELS := {
	"stealth": "Discrétion", "firepower": "Puissance", "range": "Portée", "speed": "Mobilité",
}

## slot : primary | secondary | melee | silencer | gear
## unlock : nombre de missions d'histoire terminées nécessaires.
const ITEMS := {
	"m4": {"name": "Fusil d'assaut M4", "slot": "primary", "price": 0, "unlock": 0, "icon": "w_m4", "pose": "rifle",
		"delta": {"firepower": 55, "range": 55, "speed": -8, "stealth": -15},
		"weapon": {"damage": 34, "rate": 0.11, "auto": true, "mag": 30, "reserve": 120, "spread": 3.0, "range": 700.0, "noise": 750.0, "noise_sil": 170.0},
		"pros": ["Précis à moyenne distance", "Accepte le gros silencieux"], "cons": ["Bruyant sans silencieux", "Encombrant"]},
	"ak": {"name": "Fusil d'assaut AK", "slot": "primary", "price": 900, "unlock": 1, "icon": "w_ak", "pose": "rifle",
		"delta": {"firepower": 70, "range": 45, "speed": -10, "stealth": -25},
		"weapon": {"damage": 44, "rate": 0.12, "auto": true, "mag": 30, "reserve": 150, "spread": 5.0, "range": 650.0, "noise": 850.0, "noise_sil": 850.0},
		"pros": ["Gros dégâts", "Munitions abondantes"], "cons": ["Aucun silencieux possible", "Recul fort"]},
	"sniper": {"name": "Fusil de précision", "slot": "primary", "price": 1600, "unlock": 2, "icon": "w_sniper", "pose": "sniper",
		"delta": {"firepower": 85, "range": 95, "speed": -18, "stealth": -20},
		"weapon": {"damage": 160, "rate": 1.2, "auto": false, "mag": 5, "reserve": 25, "spread": 0.4, "range": 1500.0, "noise": 1100.0, "noise_sil": 260.0},
		"pros": ["Élimine à très longue portée", "Accepte le gros silencieux"], "cons": ["Lent à recharger", "Inutile au contact", "Lourd"]},
	"smg": {"name": "Mitraillette", "slot": "primary", "price": 700, "unlock": 0, "icon": "w_smg", "pose": "rifle",
		"delta": {"firepower": 45, "range": 25, "speed": -3, "stealth": -12},
		"weapon": {"damage": 22, "rate": 0.07, "auto": true, "mag": 32, "reserve": 160, "spread": 7.0, "range": 420.0, "noise": 520.0, "noise_sil": 110.0},
		"pros": ["Légère et compacte", "Accepte le petit silencieux"], "cons": ["Courte portée", "Vide son chargeur vite"]},
	"p9": {"name": "Pistolet 9mm", "slot": "secondary", "price": 0, "unlock": 0, "icon": "w_p9", "pose": "pistol",
		"delta": {"firepower": 15, "range": 15, "stealth": -3},
		"weapon": {"damage": 28, "rate": 0.25, "auto": false, "mag": 15, "reserve": 60, "spread": 2.5, "range": 480.0, "noise": 450.0, "noise_sil": 80.0},
		"pros": ["Léger", "Accepte le petit silencieux"], "cons": ["Faibles dégâts"]},
	"p45": {"name": "Pistolet cal. 45", "slot": "secondary", "price": 450, "unlock": 1, "icon": "w_p45", "pose": "pistol",
		"delta": {"firepower": 28, "range": 18, "speed": -2, "stealth": -6},
		"weapon": {"damage": 48, "rate": 0.32, "auto": false, "mag": 8, "reserve": 40, "spread": 2.5, "range": 480.0, "noise": 560.0, "noise_sil": 100.0},
		"pros": ["Arrête net une cible", "Accepte le petit silencieux"], "cons": ["Chargeur réduit", "Plus lourd"]},
	"knife": {"name": "Couteau de combat", "slot": "melee", "price": 0, "unlock": 0, "icon": "w_knife", "pose": "knife",
		"delta": {"stealth": 5},
		"weapon": {"damage": 45, "rate": 0.45, "auto": false, "mag": 0, "reserve": 0, "spread": 0.0, "range": 52.0, "noise": 0.0, "noise_sil": 0.0},
		"pros": ["Silencieux total", "Élimination instantanée par surprise"], "cons": ["Il faut approcher la cible", "Chaque élimination est une mort"]},
	"sil_small": {"name": "Petit silencieux", "slot": "silencer", "price": 350, "unlock": 0, "icon": "w_sil_small",
		"fits": ["p9", "p45", "smg"], "delta": {"stealth": 15, "firepower": -4, "range": -4},
		"pros": ["Tirs presque inaudibles"], "cons": ["Dégâts et portée réduits"]},
	"sil_large": {"name": "Gros silencieux", "slot": "silencer", "price": 600, "unlock": 1, "icon": "w_sil_large",
		"fits": ["m4", "sniper"], "delta": {"stealth": 22, "firepower": -6, "range": -8, "speed": -3},
		"pros": ["Fusil discret"], "cons": ["Moins de portée", "Alourdit l'arme"]},
	"boots": {"name": "Bottes souples", "slot": "gear", "price": 300, "unlock": 0, "icon": "",
		"delta": {"stealth": 15, "speed": -10}, "pros": ["Pas presque silencieux"], "cons": ["Déplacement plus lent"]},
	"camo": {"name": "Tenue de camouflage", "slot": "gear", "price": 400, "unlock": 0, "icon": "",
		"delta": {"stealth": 10, "speed": -4}, "pros": ["Plus difficile à repérer de loin"], "cons": ["Ralentit légèrement"]},
	"vest": {"name": "Gilet pare-balles", "slot": "gear", "price": 500, "unlock": 1, "icon": "",
		"delta": {"firepower": 10, "stealth": -10, "speed": -12}, "pros": ["+60 d'armure"], "cons": ["Bruyant et lourd"]},
	"hack": {"name": "Kit de piratage", "slot": "gear", "price": 650, "unlock": 1, "icon": "",
		"delta": {"stealth": 12, "firepower": -5, "speed": -3}, "pros": ["+3 piratages, portée doublée"], "cons": ["Sac plus lourd", "Moins de munitions emportées"]},
	"stims": {"name": "Stimulants", "slot": "gear", "price": 350, "unlock": 2, "icon": "",
		"delta": {"speed": 15, "stealth": -8}, "pros": ["Course plus rapide"], "cons": ["Respiration bruyante"]},
	"grenades": {"name": "Ceinture de grenades", "slot": "gear", "price": 450, "unlock": 2, "icon": "",
		"delta": {"firepower": 12, "stealth": -6}, "pros": ["+2 grenades"], "cons": ["Cliquetis audible"]},
}

const ITEM_ORDER := ["m4", "smg", "ak", "sniper", "p9", "p45", "knife", "sil_small", "sil_large",
	"boots", "camo", "vest", "hack", "stims", "grenades"]

## Armes ennemies : dégâts par balle, cadence, plombs, dispersion (degrés), portée.
const ENEMY_WEAPONS := {
	"ar": {"damage": 8, "rate": 0.16, "burst": 4, "pellets": 1, "spread": 6.0, "range": 560.0},
	"shotgun": {"damage": 6, "rate": 1.0, "burst": 1, "pellets": 6, "spread": 18.0, "range": 280.0},
	"pistol": {"damage": 9, "rate": 0.45, "burst": 2, "pellets": 1, "spread": 7.0, "range": 440.0},
	"smg": {"damage": 5, "rate": 0.09, "burst": 6, "pellets": 1, "spread": 10.0, "range": 400.0},
	"sniper": {"damage": 34, "rate": 1.8, "burst": 1, "pellets": 1, "spread": 1.5, "range": 950.0},
	"lmg": {"damage": 7, "rate": 0.08, "burst": 10, "pellets": 1, "spread": 9.0, "range": 600.0},
}

## Archétypes d'ennemis : sprite, PV, arme, vitesse, portée de vue, angle de vue.
const ENEMIES := {
	# Desperados (cartel & motards)
	"jefe": {"name": "El Jefe", "sprite": "e_jefe", "hp": 220, "weapon": "ar", "speed": 95.0, "view": 380.0, "fov": 95.0, "boss": true},
	"eclaireur": {"name": "L'Éclaireur", "sprite": "e_eclaireur", "hp": 70, "weapon": "sniper", "speed": 90.0, "view": 560.0, "fov": 55.0},
	"dbrute": {"name": "La Brute", "sprite": "e_dbrute", "hp": 150, "weapon": "shotgun", "speed": 85.0, "view": 300.0, "fov": 100.0},
	"dvoyou": {"name": "Le Voyou", "sprite": "e_dvoyou", "hp": 70, "weapon": "pistol", "speed": 105.0, "view": 330.0, "fov": 100.0},
	"pyromane": {"name": "Le Pyromane", "sprite": "e_pyromane", "hp": 80, "weapon": "smg", "speed": 100.0, "view": 320.0, "fov": 100.0},
	"traqueur": {"name": "Le Traqueur", "sprite": "e_traqueur", "hp": 90, "weapon": "smg", "speed": 110.0, "view": 380.0, "fov": 90.0},
	# Syndicat (mafia industrielle)
	"parrain": {"name": "Le Parrain", "sprite": "e_parrain", "hp": 260, "weapon": "lmg", "speed": 80.0, "view": 380.0, "fov": 95.0, "boss": true},
	"executeur": {"name": "L'Exécuteur", "sprite": "e_executeur", "hp": 110, "weapon": "ar", "speed": 100.0, "view": 400.0, "fov": 90.0},
	"tireur": {"name": "Le Tireur d'élite", "sprite": "e_tireur", "hp": 80, "weapon": "sniper", "speed": 90.0, "view": 600.0, "fov": 50.0},
	"artificier": {"name": "L'Artificier", "sprite": "e_artificier", "hp": 190, "weapon": "shotgun", "speed": 80.0, "view": 300.0, "fov": 100.0},
	"tueur": {"name": "Le Tueur à gages", "sprite": "e_tueur", "hp": 90, "weapon": "pistol", "speed": 115.0, "view": 400.0, "fov": 95.0},
	"choc": {"name": "Le Choc", "sprite": "e_choc", "hp": 130, "weapon": "smg", "speed": 100.0, "view": 380.0, "fov": 90.0},
	# Gang de rue (base à piller)
	"chef": {"name": "Chef de gang", "sprite": "e_chef", "hp": 200, "weapon": "lmg", "speed": 85.0, "view": 360.0, "fov": 95.0, "boss": true},
	"gangster": {"name": "Gangster", "sprite": "e_gangster", "hp": 90, "weapon": "ar", "speed": 100.0, "view": 360.0, "fov": 95.0},
	"gbrute": {"name": "Brute", "sprite": "e_brute", "hp": 140, "weapon": "shotgun", "speed": 85.0, "view": 300.0, "fov": 100.0},
	"gvoyou": {"name": "Voyou", "sprite": "e_voyou", "hp": 65, "weapon": "pistol", "speed": 105.0, "view": 320.0, "fov": 100.0},
	"regulier": {"name": "Régulier", "sprite": "e_regulier", "hp": 85, "weapon": "smg", "speed": 100.0, "view": 350.0, "fov": 95.0},
}

## Palettes de décor par gang, utilisées par le générateur procédural.
## Chaque entrée : [clé sprite, échelle, fraction de hauteur infranchissable, bloque la vue]
const GANGS := {
	"desperados": {
		"name": "Desperados", "full": "Cartel & motards", "color": Color("c8553d"), "ground": "sand",
		"tint": Color(1.0, 0.93, 0.84), "thumb": "mission_desperados",
		"main": ["d_camp", 1.05, 0.72, true],
		"buildings": [["d_shack", 1.1, 0.7, true], ["d_sheds", 1.1, 0.7, true], ["d_tent", 1.0, 0.45, false]],
		"towers": [["d_tower", 0.95, 0.18, false]],
		"vehicles": [["d_truck", 0.85, 0.55, true], ["d_moto", 0.75, 0.5, false], ["d_moto2", 0.75, 0.5, false]],
		"cover": [["d_sandbags", 0.8, 0.6, false], ["d_barrels", 0.8, 0.5, true], ["d_barrels_tan", 0.8, 0.55, false],
			["d_crate", 0.8, 0.55, false], ["d_crate_wide", 0.8, 0.55, false], ["d_tires", 0.8, 0.55, false],
			["d_tirestack", 0.8, 0.55, false], ["d_barrier", 0.8, 0.55, false], ["d_wall", 0.85, 0.55, true],
			["d_ruin", 0.85, 0.5, true], ["d_icebox", 0.8, 0.55, true]],
		"generator": ["d_generator", 0.8, 0.55, false],
		"fences": [["d_fence_wood", 0.85, 0.35, false], ["d_fence_tin", 0.85, 0.35, true], ["d_fence_chain", 0.8, 0.3, false]],
		"nature_solid": [["d_rock", 0.8, 0.5, true], ["d_cactus", 0.75, 0.25, false], ["d_cactus2", 0.75, 0.25, false],
			["d_rockwall", 0.85, 0.55, true], ["d_rockwall2", 0.85, 0.55, true]],
		"bushes": [["d_bush", 0.75], ["d_shrub", 0.8], ["d_tree", 0.95]],
		"decals": [["d_sandpatch", 0.9], ["d_straw", 0.8]],
		"roster": ["eclaireur", "dbrute", "dvoyou", "pyromane", "traqueur", "dvoyou", "traqueur"],
		"boss": "jefe", "cameras": false,
	},
	"syndicat": {
		"name": "Syndicat", "full": "Mafia industrielle", "color": Color("4f7fb8"), "ground": "asphalt",
		"tint": Color(0.78, 0.84, 0.98), "thumb": "mission_syndicat",
		"main": ["s_warehouse", 0.95, 0.75, true],
		"buildings": [["s_cabin", 1.0, 0.7, true], ["s_booth", 1.0, 0.7, true], ["s_checkpoint", 0.95, 0.65, true], ["s_loading", 0.95, 0.5, true]],
		"towers": [["s_lighttower", 0.95, 0.2, false]],
		"vehicles": [["s_car", 0.85, 0.6, true], ["s_cont_red", 1.0, 0.75, true], ["s_cont_blue", 1.0, 0.75, true], ["s_cont_green", 1.0, 0.75, true]],
		"cover": [["s_barrels", 0.8, 0.55, false], ["s_dumpster", 0.85, 0.6, true], ["s_dumpster2", 0.85, 0.6, true],
			["s_pallet", 0.8, 0.5, false], ["s_roadblock", 0.8, 0.45, false], ["s_jersey", 0.85, 0.6, false],
			["s_solar", 0.85, 0.5, false], ["s_ac", 0.8, 0.6, true]],
		"generator": ["s_generator", 0.85, 0.6, false],
		"fences": [["s_fence", 0.85, 0.3, false], ["s_wall", 0.8, 0.55, true]],
		"nature_solid": [["s_rubble", 0.75, 0.4, false], ["s_jersey", 0.85, 0.6, false]],
		"bushes": [],
		"decals": [["s_debris", 0.8]],
		"roster": ["executeur", "tireur", "artificier", "tueur", "choc", "executeur", "choc"],
		"boss": "parrain", "cameras": true,
	},
	"gang": {
		"name": "La Meute", "full": "Gang de rue", "color": Color("9a8c5a"), "ground": "dirt",
		"tint": Color(0.88, 0.9, 0.86), "thumb": "mission_gang",
		"main": ["g_base", 1.25, 0.72, true],
		"buildings": [["g_shed", 1.25, 0.7, true], ["g_shed2", 1.2, 0.7, true], ["g_tent", 1.1, 0.45, false]],
		"towers": [["g_tower", 1.1, 0.18, false]],
		"vehicles": [["g_car", 1.0, 0.6, true], ["g_container", 1.05, 0.75, true]],
		"cover": [["g_sandbags", 1.0, 0.6, false], ["g_barrels", 1.0, 0.55, true], ["g_crate", 1.1, 0.55, false],
			["g_crate2", 1.1, 0.55, false], ["g_bench", 1.0, 0.5, false], ["g_wall", 1.0, 0.6, true],
			["g_barrier", 1.0, 0.55, false], ["g_tires", 1.0, 0.55, false]],
		"generator": ["d_generator", 0.8, 0.55, false],
		"fences": [["g_fence", 1.0, 0.3, false], ["g_fence_flag", 1.0, 0.3, false]],
		"nature_solid": [["g_rock", 1.0, 0.5, true]],
		"bushes": [["g_bush", 1.0], ["g_tree", 1.2]],
		"decals": [["g_grass", 1.0]],
		"roster": ["gangster", "gbrute", "gvoyou", "regulier", "gangster", "gvoyou"],
		"boss": "chef", "cameras": false,
	},
}

## Contrats : 3 cartes par gang, chacune générée à partir d'une graine fixe.
## story : index dans l'histoire (-1 = contrat annexe). requires : missions d'histoire terminées.
const CONTRACTS := [
	{"id": "d1", "gang": "desperados", "seed": 1103, "name": "Poussière", "story": 0, "requires": 0, "difficulty": 1,
		"objective": "crates", "reward": 1200, "bonus": 700,
		"brief": "Un camp de motards dans le désert garde des caisses marquées « toxines ». La Fondation veut qu'elles disparaissent avant qu'elles ne servent."},
	{"id": "d2", "gang": "desperados", "seed": 2207, "name": "Ferraille", "story": -1, "requires": 0, "difficulty": 1,
		"objective": "cash", "reward": 700, "bonus": 450,
		"brief": "Les Desperados planquent la recette de la semaine dans leur camp. Personne ne regrettera cet argent."},
	{"id": "d3", "gang": "desperados", "seed": 3301, "name": "Mirage", "story": -1, "requires": 1, "difficulty": 2,
		"objective": "sabotage", "reward": 1000, "bonus": 600,
		"brief": "Un relais radio du cartel coordonne leurs convois. Piratez-le pour couper leurs communications."},
	{"id": "s1", "gang": "syndicat", "seed": 4409, "name": "Acier", "story": 1, "requires": 1, "difficulty": 2,
		"objective": "documents", "reward": 2000, "bonus": 1000,
		"brief": "Le Parrain tient des registres sur ses « clients ». La Fondation veut savoir qui achète ses services."},
	{"id": "s2", "gang": "syndicat", "seed": 5501, "name": "Néon", "story": -1, "requires": 1, "difficulty": 2,
		"objective": "cash", "reward": 1300, "bonus": 800,
		"brief": "Un entrepôt du Syndicat blanchit l'argent du port. Servez-vous."},
	{"id": "s3", "gang": "syndicat", "seed": 6607, "name": "Béton", "story": -1, "requires": 2, "difficulty": 3,
		"objective": "sabotage", "reward": 1700, "bonus": 1000,
		"brief": "Le réseau de caméras du Syndicat surveille la moitié du quartier industriel. Mettez-le hors service."},
	{"id": "g1", "gang": "gang", "seed": 7703, "name": "Rouille", "story": 2, "requires": 2, "difficulty": 3,
		"objective": "samples", "reward": 2600, "bonus": 1400,
		"brief": "La Meute a intercepté un convoi de la Fondation. Récupérez les échantillons scellés. Ne les ouvrez pas."},
	{"id": "g2", "gang": "gang", "seed": 8807, "name": "Cendres", "story": -1, "requires": 2, "difficulty": 2,
		"objective": "cash", "reward": 1200, "bonus": 700,
		"brief": "La Meute vend ce qu'elle pille. Leur caisse est pleine."},
	{"id": "g3", "gang": "gang", "seed": 9901, "name": "Meute", "story": -1, "requires": 3, "difficulty": 3,
		"objective": "documents", "reward": 1800, "bonus": 1000,
		"brief": "Le chef de la Meute a gardé les bordereaux du convoi. Ils prouvent d'où venaient les échantillons."},
]

const OBJECTIVES := {
	"crates": {"label": "Récupérer les caisses de « toxines »", "count": 3, "prop": "d_crate"},
	"documents": {"label": "Voler les registres", "count": 1, "prop": "doc"},
	"samples": {"label": "Récupérer les échantillons scellés", "count": 2, "prop": "g_crate2"},
	"cash": {"label": "Piller la caisse du gang", "count": 1, "prop": "safe"},
	"sabotage": {"label": "Pirater le relais", "count": 1, "prop": "relay"},
}

## Messages de la Fondation et révélations, débloqués au fil de l'histoire.
const MESSAGES := [
	{"after": 0, "from": "H. Vauclair — Fondation Lumen", "title": "Bienvenue, Phantom",
		"body": "Le monde est coupé en deux et chaque camp prépare la guerre. La Fondation Lumen, elle, prépare la paix.\n\nVous avez prêté serment. En échange, nous vous offrons des moyens, un hangar et une cause qui vaut la peine.\n\nPremière cible : un camp de motards qui stocke des toxines. Nous comptons sur votre discrétion."},
	{"after": 1, "from": "H. Vauclair — Fondation Lumen", "title": "Bon travail",
		"body": "Les caisses sont entre de bonnes mains. Grâce à vous, ces toxines ne tueront personne.\n\nProchaine étape : le Syndicat. Son Parrain tient des registres. Nous devons savoir qui le paie."},
	{"after": 1, "from": "Radio libre — Zone Sud", "title": "Épidémie à San Isidro",
		"body": "… le village de San Isidro est placé en quarantaine. Le convoi de vaccins de la Croix Blanche, attendu la semaine dernière, n'est jamais arrivé. Il aurait été attaqué près d'un camp de motards …"},
	{"after": 2, "from": "H. Vauclair — Fondation Lumen", "title": "Les registres",
		"body": "Les registres du Parrain sont précieux. Ne les lisez pas : ce sont des affaires d'État.\n\nUne dernière mission. La Meute a intercepté un convoi qui nous appartient. Ramenez les échantillons scellés, et votre serment sera accompli."},
	{"after": 2, "from": "Inconnu", "title": "Vous ne savez pas pour qui vous travaillez",
		"body": "Les caisses que vous avez volées aux motards ne contenaient pas des toxines. C'étaient les vaccins de San Isidro. Trois villages en paient le prix.\n\nLe Syndicat était payé par Lumen pour détourner les convois. Lisez les registres."},
	{"after": 3, "from": "H. Vauclair — Fondation Lumen", "title": "Phase 3",
		"body": "Les échantillons Aube-7 sont la clé. Une fois diffusés, seule la Fondation possédera le remède. Les deux blocs devront s'agenouiller, et la guerre n'aura jamais lieu.\n\nC'est la paix, Phantom. Livrez les échantillons. Vous avez prêté serment."},
]

## Dossiers trouvés sur le terrain (un par carte d'histoire, ramassable).
const INTEL := {
	"d1": {"title": "Bordereau de livraison", "body": "Croix Blanche — Lot 77-B — Vaccins (souche Aube) — Destination : San Isidro. Conserver au froid. NE PAS OUVRIR."},
	"s1": {"title": "Registre du Parrain", "body": "Versement : Fondation Lumen, 40 000. Objet : interception des convois Croix Blanche. Contact : H. V."},
	"g1": {"title": "Note de laboratoire Lumen", "body": "Aube-7 : pathogène à diffusion lente. Remède exclusif Lumen. Diffusion prévue en phase 3, simultanément dans les deux blocs."},
	"d3": {"title": "Fréquence capturée", "body": "« … le camion de la Fondation passera la nuit. Ils paient double pour qu'on ne pose pas de questions. »"},
	"s3": {"title": "Bande de surveillance", "body": "Une femme en manteau gris remet une mallette au Parrain. Horodatage : la veille de l'attaque du convoi."},
	"g3": {"title": "Bordereau du convoi", "body": "Expéditeur : Fondation Lumen, laboratoire 4. Contenu : Aube-7 (12 doses). Destinataire : classifié."},
}
