"""Rendu de contrôle d'une carte générée : python3 render_map.py carte.json sprites/ sortie.png"""
import json, sys, math
from PIL import Image, ImageDraw
m = json.load(open(sys.argv[1])); sp = sys.argv[2]
S = 0.25
im = Image.new('RGBA', (int(m['w']*S), int(m['h']*S)), {'sand': (196,170,120), 'asphalt': (70,72,76), 'dirt': (110,110,80)}[m['ground']] + (255,))
d = ImageDraw.Draw(im)
for p in sorted(m['props'], key=lambda p: p['y']):
    try:
        spr = Image.open(f"{sp}/{p['key']}.png")
    except FileNotFoundError:
        continue
    w, h = int(spr.width*p['scale']*S), int(spr.height*p['scale']*S)
    spr = spr.resize((max(1,w), max(1,h)))
    if p['rot']:
        spr = spr.rotate(-math.degrees(p['rot']), expand=True)
        im.alpha_composite(spr, (int(p['x']*S - spr.width/2), int(p['y']*S - spr.height/2)))
    else:
        im.alpha_composite(spr, (int(p['x']*S - w/2), int(p['y']*S - h)))
    r = p['solid']; d.rectangle([r[0]*S, r[1]*S, (r[0]+r[2])*S, (r[1]+r[3])*S], outline=(255,0,0,180))
for b in m['bushes']:
    d.ellipse([(b['x']-b['radius'])*S, (b['y']-b['radius'])*S, (b['x']+b['radius'])*S, (b['y']+b['radius'])*S], outline=(0,200,0))
c = m['compound']; d.rectangle([c[0]*S, c[1]*S, (c[0]+c[2])*S, (c[1]+c[3])*S], outline=(255,255,0))
def dot(x, y, col, r=5): d.ellipse([x*S-r, y*S-r, x*S+r, y*S+r], fill=col)
for e in m['enemies']:
    dot(e['x'], e['y'], (255,40,40)); 
    pts = [(e['x'], e['y'])] + [tuple(q) for q in e['route']]
    if len(pts) > 1: d.line([(x*S, y*S) for x, y in pts], fill=(255,120,120), width=1)
for o in m['objectives']: dot(o['x'], o['y'], (255,215,0), 7)
for l in m['loot']: dot(l['x'], l['y'], (0,255,120) if l['kind']=='cash' else (120,180,255), 4)
for h in m['hackables']: dot(h['x'], h['y'], (200,0,255), 5)
for cam in m['cameras']: dot(cam['x'], cam['y'], (255,0,200), 4)
dot(*m['spawn'], (0,120,255), 8); dot(*m['extract'], (0,255,255), 6)
im.save(sys.argv[3])
