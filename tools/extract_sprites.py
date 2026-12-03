"""Découpe grossière des planches de concept en sprites PNG transparents.

Usage: python3 -I tools/extract_sprites.py <dossier_images> <dossier_sortie>
Le fond (connecté aux bords du recadrage) est retiré par remplissage avec tolérance.
"""
import sys
from collections import deque
from PIL import Image

# nom: (fichier, (x0, y0, x1, y1), tolérance)
CROPS = {
    # ---- Joueur (4.webp, fond transparent)
    'player_rifle':  ('4.webp', (95, 105, 290, 365), 40),
    'player_sniper': ('4.webp', (400, 105, 600, 365), 40),
    'player_pistol': ('4.webp', (685, 105, 850, 365), 40),
    'player_grenade': ('4.webp', (965, 105, 1135, 365), 40),
    'player_knife':  ('4.webp', (1250, 105, 1425, 365), 40),
    # ---- Ennemis génériques de la base de gang (4.webp)
    'e_gangster':  ('4.webp', (85, 545, 300, 820), 40),
    'e_brute':     ('4.webp', (385, 545, 595, 820), 40),
    'e_voyou':     ('4.webp', (680, 545, 855, 820), 40),
    'e_regulier':  ('4.webp', (955, 545, 1145, 820), 40),
    'e_chef':      ('4.webp', (1240, 540, 1460, 820), 40),
    # ---- Desperados (1.jpg, fond beige)
    'e_jefe':       ('1.jpg', (110, 140, 385, 495), 26),
    'e_eclaireur':  ('1.jpg', (430, 140, 705, 495), 26),
    'e_dbrute':     ('1.jpg', (720, 140, 1005, 495), 26),
    'e_dvoyou':     ('1.jpg', (1025, 140, 1280, 495), 26),
    'e_pyromane':   ('1.jpg', (1305, 140, 1585, 495), 26),
    'e_traqueur':   ('1.jpg', (1645, 140, 1885, 495), 26),
    # ---- Syndicat (1.jpg)
    'e_parrain':    ('1.jpg', (100, 765, 400, 1125), 26),
    'e_executeur':  ('1.jpg', (430, 770, 695, 1125), 26),
    'e_tireur':     ('1.jpg', (730, 760, 1025, 1125), 26),
    'e_artificier': ('1.jpg', (1035, 760, 1315, 1125), 26),
    'e_tueur':      ('1.jpg', (1370, 775, 1570, 1125), 26),
    'e_choc':       ('1.jpg', (1645, 765, 1885, 1125), 26),
    # ---- Base du joueur (5.webp, fond sombre)
    'hangar':    ('5.webp', (775, 95, 1262, 397), 18),
    'workshop':  ('5.webp', (912, 413, 1084, 525), 18),
    'armory':    ('5.webp', (1122, 413, 1299, 525), 18),
    'medbay':    ('5.webp', (1322, 398, 1482, 548), 18),
    'tent':      ('5.webp', (943, 538, 1059, 637), 18),
    'tank':      ('5.webp', (1238, 543, 1294, 637), 18),
    'lockers':   ('5.webp', (1163, 546, 1217, 632), 18),
    'vending':   ('5.webp', (1073, 546, 1142, 637), 18),
    'opsdesk':   ('5.webp', (1318, 562, 1430, 637), 18),
    'lamp':      ('5.webp', (1393, 633, 1452, 817), 18),
    'shelter':   ('5.webp', (775, 535, 850, 637), 18),
    'door_big':  ('5.webp', (865, 535, 925, 637), 18),
    # ---- Base de gang à piller (5.webp gauche)
    'g_base':       ('5.webp', (20, 74, 422, 442), 18),
    'g_tower':      ('5.webp', (443, 243, 527, 457), 9),
    'g_shed':       ('5.webp', (548, 258, 627, 357), 9),
    'g_shed2':      ('5.webp', (643, 253, 737, 357), 9),
    'g_tent':       ('5.webp', (588, 383, 727, 482), 9),
    'g_fence_flag': ('5.webp', (23, 463, 227, 537), 9),
    'g_fence':      ('5.webp', (258, 463, 517, 537), 9),
    'g_car':        ('5.webp', (23, 538, 172, 617), 18),
    'g_container':  ('5.webp', (88, 618, 242, 697), 18),
    'g_sandbags':   ('5.webp', (318, 548, 422, 602), 18),
    'g_crate':      ('5.webp', (188, 558, 222, 602), 18),
    'g_bench':      ('5.webp', (243, 553, 302, 602), 18),
    'g_wall':       ('5.webp', (328, 668, 407, 722), 18),
    'g_barrier':    ('5.webp', (203, 713, 272, 762), 18),
    'g_barrels':    ('5.webp', (648, 583, 727, 652), 18),
    'g_tires':      ('5.webp', (698, 653, 737, 702), 18),
    'g_crate2':     ('5.webp', (598, 663, 647, 707), 18),
    'g_tree':       ('5.webp', (213, 838, 292, 962), 9),
    'g_bush':       ('5.webp', (28, 703, 152, 762), 18),
    'g_rock':       ('5.webp', (53, 878, 187, 962), 18),
    'g_grass':      ('5.webp', (498, 838, 737, 962), 18),
    # ---- Camp des Desperados (2.jpg gauche, fond sombre jpg)
    'd_camp':      ('2.jpg', (28, 125, 562, 600), 12),
    'd_tower':     ('2.jpg', (596, 328, 702, 622), 9),
    'd_shack':     ('2.jpg', (723, 333, 847, 487), 9),
    'd_sheds':     ('2.jpg', (858, 338, 982, 482), 9),
    'd_tent':      ('2.jpg', (783, 508, 972, 646), 9),
    'd_fence_wood': ('2.jpg', (28, 623, 307, 712), 9),
    'd_fence_tin': ('2.jpg', (343, 628, 602, 712), 9),
    'd_moto':      ('2.jpg', (28, 733, 142, 802), 9),
    'd_moto2':     ('2.jpg', (143, 723, 242, 797), 9),
    'd_tires':     ('2.jpg', (318, 738, 407, 802), 24),
    'd_sandbags':  ('2.jpg', (423, 728, 562, 802), 24),
    'd_barrier':   ('2.jpg', (596, 748, 692, 802), 24),
    'd_icebox':    ('2.jpg', (853, 648, 937, 762), 9),
    'd_truck':     ('2.jpg', (108, 818, 324, 937), 24),
    'd_fence_chain': ('2.jpg', (346, 833, 452, 942), 9),
    'd_generator': ('2.jpg', (638, 818, 742, 887), 24),
    'd_barrels':   ('2.jpg', (863, 778, 967, 872), 24),
    'd_wall':      ('2.jpg', (428, 893, 547, 972), 24),
    'd_crate':     ('2.jpg', (798, 883, 852, 950), 9),
    'd_crate_wide': ('2.jpg', (903, 1043, 977, 1107), 9),
    'd_barrels_tan': ('2.jpg', (635, 903, 702, 962), 24),
    'd_tirestack': ('2.jpg', (928, 878, 977, 937), 24),
    'd_bush':      ('2.jpg', (38, 938, 202, 1032), 24),
    'd_ruin':      ('2.jpg', (378, 948, 492, 1042), 24),
    'd_rockwall':  ('2.jpg', (33, 1048, 117, 1102), 24),
    'd_rockwall2': ('2.jpg', (338, 1048, 430, 1102), 24),
    'd_shrub':     ('2.jpg', (558, 1058, 712, 1122), 24),
    'd_rock':      ('2.jpg', (48, 1178, 237, 1292), 24),
    'd_tree':      ('2.jpg', (283, 1118, 387, 1277), 9),
    'd_straw':     ('2.jpg', (538, 1138, 642, 1197), 24),
    'd_cactus':    ('2.jpg', (650, 1148, 702, 1242), 24),
    'd_cactus2':   ('2.jpg', (693, 1203, 742, 1292), 24),
    'd_sandpatch': ('2.jpg', (703, 1118, 982, 1292), 24),
    # ---- Repaire du Syndicat (2.jpg droite)
    's_warehouse': ('2.jpg', (1023, 128, 1682, 592), 22),
    's_solar':     ('2.jpg', (1713, 488, 1807, 577), 22),
    's_ac':        ('2.jpg', (1908, 498, 1962, 577), 22),
    's_booth':     ('2.jpg', (1028, 618, 1167, 752), 22),
    's_lighttower': ('2.jpg', (1193, 598, 1292, 787), 22),
    's_cabin':     ('2.jpg', (1323, 618, 1502, 737), 22),
    's_checkpoint': ('2.jpg', (1523, 608, 1752, 747), 22),
    's_loading':   ('2.jpg', (1768, 603, 1972, 752), 22),
    's_fence':     ('2.jpg', (1028, 793, 1282, 907), 9),
    's_roadblock': ('2.jpg', (1313, 758, 1392, 812), 22),
    's_jersey':    ('2.jpg', (1298, 833, 1457, 892), 22),
    's_wall':      ('2.jpg', (1476, 778, 1662, 892), 22),
    's_lamp':      ('2.jpg', (1668, 748, 1732, 892), 22),
    's_gate':      ('2.jpg', (1733, 783, 1972, 892), 22),
    's_cont_red':  ('2.jpg', (1453, 913, 1607, 1012), 22),
    's_cont_blue': ('2.jpg', (1628, 913, 1782, 1012), 22),
    's_cont_green': ('2.jpg', (1808, 913, 1962, 1012), 22),
    's_car':       ('2.jpg', (1033, 953, 1222, 1077), 22),
    's_van':       ('2.jpg', (1228, 923, 1422, 1092), 22),
    's_barrels':   ('2.jpg', (1433, 1028, 1602, 1102), 22),
    's_dumpster':  ('2.jpg', (1618, 1028, 1692, 1102), 22),
    's_dumpster2': ('2.jpg', (1703, 1028, 1787, 1102), 22),
    's_generator': ('2.jpg', (1803, 1033, 1882, 1097), 22),
    's_pallet':    ('2.jpg', (1898, 1038, 1967, 1102), 22),
    's_rubble':    ('2.jpg', (1838, 1118, 1967, 1202), 22),
    's_debris':    ('2.jpg', (1838, 1218, 1967, 1297), 22),
    # ---- Vignettes de missions (recadrage simple)
    'mission_desperados': ('2.jpg', (30, 125, 560, 600), -1),
    'mission_syndicat':   ('2.jpg', (1025, 100, 1665, 585), -1),
    'mission_gang':       ('5.webp', (20, 74, 422, 442), -1),
    # ---- Armurerie (3.webp, fond clair)
    'w_sniper':    ('3.webp', (400, 105, 1550, 325), 40),
    'w_m4':        ('3.webp', (140, 350, 905, 590), 40),
    'w_ak':        ('3.webp', (1085, 380, 1890, 590), 40),
    'w_p9':        ('3.webp', (150, 630, 410, 805), 40),
    'w_p45':       ('3.webp', (605, 625, 910, 805), 40),
    'w_smg':       ('3.webp', (1045, 625, 1435, 810), 40),
    'w_knife':     ('3.webp', (1535, 675, 1900, 760), 40),
    'w_sil_small': ('3.webp', (275, 950, 775, 1060), 40),
    'w_sil_large': ('3.webp', (1110, 945, 1760, 1060), 40),
}


def remove_background(im: Image.Image, tol: int) -> Image.Image:
    im = im.convert('RGBA')
    if tol < 0:
        return im
    w, h = im.size
    px = im.load()
    seen = bytearray(w * h)
    q = deque()
    for x in range(w):
        q.append((x, 0)); q.append((x, h - 1))
    for y in range(h):
        q.append((0, y)); q.append((w - 1, y))
    # Couleur de référence : médiane des coins
    corners = sorted(px[c] for c in [(0, 0), (w - 1, 0), (0, h - 1), (w - 1, h - 1)])
    ref = corners[1]
    transparent_bg = ref[3] < 20
    def close(p):
        if p[3] < 20:
            return True
        if transparent_bg:  # fond déjà transparent : ne retirer que la transparence
            return False
        return max(abs(p[0] - ref[0]), abs(p[1] - ref[1]), abs(p[2] - ref[2])) <= tol
    while q:
        x, y = q.popleft()
        i = y * w + x
        if seen[i]:
            continue
        seen[i] = 1
        p = px[x, y]
        if not close(p):
            continue
        px[x, y] = (0, 0, 0, 0)
        for nx, ny in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
            if 0 <= nx < w and 0 <= ny < h and not seen[ny * w + nx]:
                q.append((nx, ny))
    return im.crop(im.getbbox() or (0, 0, w, h))


def main(src: str, out: str) -> None:
    import json
    sizes = {}
    cache = {}
    for name, (fname, box, tol) in CROPS.items():
        if fname not in cache:
            cache[fname] = Image.open(f'{src}/{fname}').convert('RGBA')
        sprite = remove_background(cache[fname].crop(box), tol)
        sprite.save(f'{out}/{name}.png')
        sizes[name] = list(sprite.size)
        print(name, sprite.size)
    with open(f'{out}/sizes.json', 'w') as f:
        json.dump(sizes, f, indent=0, sort_keys=True)


if __name__ == '__main__':
    main(sys.argv[1], sys.argv[2])
