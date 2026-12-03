"""Découpe grossière des planches de concept en sprites PNG transparents.

Usage: python3 -I tools/extract_sprites.py <dossier_images> <dossier_sortie>
Le fond (connecté aux bords du recadrage) est retiré par remplissage avec tolérance.
"""
import sys
from collections import deque
from PIL import Image

# nom: (fichier, (x0, y0, x1, y1), tolérance)
CROPS = {
    # Joueur (4.webp, fond blanc)
    'player_rifle':  ('4.webp', (95, 105, 290, 365), 40),
    'player_sniper': ('4.webp', (400, 105, 600, 365), 40),
    'player_pistol': ('4.webp', (685, 105, 850, 365), 40),
    'player_knife':  ('4.webp', (1250, 105, 1425, 365), 40),
    # Base du joueur (5.webp, fond sombre)
    'hangar':    ('5.webp', (775, 95, 1262, 397), 18),
    'workshop':  ('5.webp', (912, 413, 1084, 525), 18),
    'armory':    ('5.webp', (1122, 413, 1299, 525), 18),
    'medbay':    ('5.webp', (1322, 398, 1482, 548), 18),
    'parking':   ('5.webp', (768, 643, 1092, 818), 18),
    'tent':      ('5.webp', (943, 538, 1059, 637), 18),
    'tank':      ('5.webp', (1238, 543, 1294, 637), 18),
    'lockers':   ('5.webp', (1163, 546, 1217, 632), 18),
    'vending':   ('5.webp', (1073, 546, 1142, 637), 18),
    'opsdesk':   ('5.webp', (1318, 562, 1430, 637), 18),
    'lamp':      ('5.webp', (1393, 633, 1452, 817), 18),
    # Vignettes de missions (2.jpg, recadrage simple sans détourage)
    'mission_desperados': ('2.jpg', (30, 125, 560, 600), -1),
    'mission_syndicat':   ('2.jpg', (1025, 100, 1665, 585), -1),
    # Armurerie (3.webp, fond clair)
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
    cache = {}
    for name, (fname, box, tol) in CROPS.items():
        if fname not in cache:
            cache[fname] = Image.open(f'{src}/{fname}').convert('RGBA')
        sprite = remove_background(cache[fname].crop(box), tol)
        sprite.save(f'{out}/{name}.png')
        print(name, sprite.size)


if __name__ == '__main__':
    main(sys.argv[1], sys.argv[2])
