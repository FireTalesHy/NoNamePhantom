"""Pré-calcule les bruitages de Black Phantom en fichiers WAV (aucune synthèse à l'exécution).

Usage : python3 tools/gen_sfx.py game/assets/sfx
"""
import sys, os, wave
import numpy as np

SR = 44100
rng = np.random.default_rng(7)


def t(d):
    return np.arange(int(SR * d)) / SR


def env(n, a=0.002, d=0.2, curve=4.0):
    x = np.arange(n) / SR
    e = np.minimum(1.0, x / max(a, 1e-4)) * np.exp(-np.maximum(0, x - a) / d * curve / 4)
    return e


def lowpass(x, cut):
    # Filtre passe-bas simple (un pôle), appliqué deux fois.
    a = np.exp(-2 * np.pi * cut / SR)
    for _ in range(2):
        y = np.empty_like(x)
        acc = 0.0
        for i in range(len(x)):
            acc = (1 - a) * x[i] + a * acc
            y[i] = acc
        x = y
    return x


def lp_fast(x, cut):
    # Passe-bas par FFT (rapide pour les longs sons).
    f = np.fft.rfft(x)
    fr = np.fft.rfftfreq(len(x), 1 / SR)
    f *= 1 / (1 + (fr / cut) ** 4)
    return np.fft.irfft(f, len(x))


def hp_fast(x, cut):
    f = np.fft.rfft(x)
    fr = np.fft.rfftfreq(len(x), 1 / SR)
    f *= 1 / (1 + (cut / np.maximum(fr, 1)) ** 4)
    return np.fft.irfft(f, len(x))


def noise(d):
    return rng.uniform(-1, 1, int(SR * d))


def norm(x, peak=0.9):
    m = np.max(np.abs(x)) or 1
    return x / m * peak


def fade(x, ms=6):
    n = int(SR * ms / 1000)
    x[:n] *= np.linspace(0, 1, n)
    x[-n:] *= np.linspace(1, 0, n)
    return x


def save(dir_, name, x, peak=0.9):
    x = fade(norm(x, peak))
    data = (np.clip(x, -1, 1) * 32767).astype(np.int16)
    with wave.open(os.path.join(dir_, name + ".wav"), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(data.tobytes())


def gunshot(d=0.6, body=110, crack=4000, decay=0.12, tail=0.4):
    n = int(SR * d)
    tt = t(d)
    crack_n = hp_fast(noise(d), crack) * env(n, 0.0005, 0.02)
    boom = lp_fast(noise(d), 900) * env(n, 0.001, decay) * 2.0
    thump = np.sin(2 * np.pi * body * tt * np.exp(-tt * 6)) * env(n, 0.001, 0.08) * 1.4
    rever = lp_fast(noise(d), 2200) * env(n, 0.02, tail) * 0.25
    return crack_n * 0.8 + boom + thump + rever


def main(out):
    os.makedirs(out, exist_ok=True)
    save(out, "shot_rifle", gunshot(0.7, 95, 3500, 0.10, 0.5))
    save(out, "shot_pistol", gunshot(0.5, 140, 4500, 0.07, 0.3), 0.8)
    save(out, "shot_smg", gunshot(0.35, 150, 5000, 0.05, 0.18), 0.75)
    save(out, "shot_sniper", gunshot(1.4, 70, 3000, 0.18, 1.2))
    save(out, "shot_shotgun", gunshot(0.9, 80, 2500, 0.16, 0.7))
    # Tir ennemi lointain : plus sourd.
    save(out, "shot_far", lp_fast(gunshot(0.8, 90, 3000, 0.12, 0.6), 1200), 0.6)
    # Explosion.
    d = 2.2
    n = int(SR * d)
    tt = t(d)
    x = lp_fast(noise(d), 500) * env(n, 0.004, 0.9) * 2
    x += np.sin(2 * np.pi * 45 * tt * np.exp(-tt * 1.5)) * env(n, 0.002, 0.5) * 1.5
    x += hp_fast(noise(d), 2500) * env(n, 0.001, 0.05) * 0.5
    x += lp_fast(noise(d), 1500) * env(n, 0.15, 1.6) * 0.35 * (rng.uniform(0, 1, n) > 0.985)  # débris
    save(out, "explosion", x)
    # Pas (3 variantes) : sable/gravier.
    for i in range(3):
        d = 0.16
        n = int(SR * d)
        x = lp_fast(noise(d), 1800 + i * 500) * env(n, 0.004, 0.04)
        x += hp_fast(noise(d), 4000) * env(n, 0.002, 0.02) * 0.4
        save(out, "step%d" % i, x, 0.5)
    # Rechargement : deux clics métalliques.
    d = 0.7
    n = int(SR * d)
    tt = t(d)
    x = np.zeros(n)
    for at, f in [(0.05, 2400), (0.38, 1800), (0.5, 3100)]:
        k = int(at * SR)
        m = int(0.06 * SR)
        seg = (np.sin(2 * np.pi * f * tt[:m]) * 0.5 + hp_fast(noise(0.06), 3000)) * env(m, 0.0005, 0.02)
        x[k:k + m] += seg
    save(out, "reload", x, 0.6)
    # Clic à vide.
    d = 0.12
    n = int(SR * d)
    save(out, "dry", hp_fast(noise(d), 3500) * env(n, 0.0003, 0.015), 0.5)
    # Impact chair / ricochet.
    d = 0.25
    n = int(SR * d)
    save(out, "hit", lp_fast(noise(d), 700) * env(n, 0.001, 0.05) + np.sin(2 * np.pi * 90 * t(d)) * env(n, 0.001, 0.04), 0.7)
    d = 0.5
    n = int(SR * d)
    tt = t(d)
    rico = np.sin(2 * np.pi * (3200 - 2400 * tt) * tt) * env(n, 0.001, 0.25) * 0.5 + hp_fast(noise(d), 3000) * env(n, 0.0005, 0.02)
    save(out, "ricochet", rico, 0.45)
    # Couteau / neutralisation.
    d = 0.3
    n = int(SR * d)
    sw = hp_fast(noise(d), 1500) * np.sin(np.pi * np.arange(n) / n) ** 2
    save(out, "swish", lp_fast(sw, 6000), 0.5)
    d = 0.4
    n = int(SR * d)
    save(out, "takedown", lp_fast(noise(d), 400) * env(n, 0.005, 0.12) + np.sin(2 * np.pi * 70 * t(d)) * env(n, 0.003, 0.1), 0.7)
    # Lancer de grenade + rebond.
    d = 0.5
    n = int(SR * d)
    x = np.zeros(n)
    for at in (0.0, 0.25, 0.38):
        k = int(at * SR)
        m = int(0.05 * SR)
        x[k:k + m] += np.sin(2 * np.pi * 900 * t(0.05)) * env(m, 0.0005, 0.015)
    save(out, "grenade_bounce", x, 0.5)
    # Piratage : bips numériques.
    d = 0.6
    tt = t(d)
    n = len(tt)
    x = np.zeros(n)
    for i, f in enumerate([1200, 1600, 2000, 2600]):
        k = int(i * 0.11 * SR)
        m = int(0.07 * SR)
        x[k:k + m] += np.sign(np.sin(2 * np.pi * f * tt[:m])) * 0.3 * env(m, 0.001, 0.05)
    save(out, "hack", lp_fast(x, 5000), 0.45)
    # Alerte « ! » (ennemi qui repère).
    d = 0.35
    tt = t(d)
    n = len(tt)
    x = np.sin(2 * np.pi * (700 + 500 * tt / d) * tt) * env(n, 0.002, 0.2)
    save(out, "spotted", x, 0.5)
    # Sirène d'alarme (boucle 2 s).
    d = 2.0
    tt = t(d)
    f = 650 + 300 * (0.5 - 0.5 * np.cos(2 * np.pi * tt / d))
    ph = 2 * np.pi * np.cumsum(f) / SR
    x = np.sign(np.sin(ph)) * 0.4 + np.sin(ph * 2) * 0.2
    save(out, "alarm_loop", lp_fast(x, 2500), 0.35)
    # Ambiances en boucle (8 s, raccord en fondu croisé).
    def loop(x, xf=1.0):
        k = int(xf * SR)
        x = x.copy()
        x[:k] = x[:k] * np.linspace(0, 1, k) + x[-k:] * np.linspace(1, 0, k)
        return x[:-k]
    d = 9.0
    tt = t(d)
    wind = lp_fast(noise(d), 500) * (0.6 + 0.4 * np.sin(2 * np.pi * tt / 4.5))
    wind += hp_fast(lp_fast(noise(d), 3000), 1200) * 0.15 * (0.5 + 0.5 * np.sin(2 * np.pi * tt / 3.0 + 1))
    save(out, "amb_desert", loop(wind), 0.35)
    city = lp_fast(noise(d), 220) * 0.8 + np.sin(2 * np.pi * 60 * tt) * 0.08 + np.sin(2 * np.pi * 120 * tt) * 0.04
    rain = hp_fast(noise(d), 2500) * 0.25
    save(out, "amb_city", loop(city + rain), 0.35)
    forest = lp_fast(noise(d), 700) * (0.5 + 0.3 * np.sin(2 * np.pi * tt / 3)) * 0.8
    for k in range(6):  # croassements lointains
        at = rng.uniform(0.5, 7.5)
        m = int(0.25 * SR)
        s0 = int(at * SR)
        forest[s0:s0 + m] += np.sin(2 * np.pi * 520 * t(0.25) + 6 * np.sin(2 * np.pi * 30 * t(0.25))) * env(m, 0.01, 0.15) * 0.08
    save(out, "amb_wild", loop(forest), 0.35)
    hangar = lp_fast(noise(d), 160) * 0.7 + np.sin(2 * np.pi * 50 * tt) * 0.06 + np.sin(2 * np.pi * 100 * tt) * 0.05
    hangar += hp_fast(noise(d), 6000) * 0.02
    save(out, "amb_hangar", loop(hangar), 0.3)
    # Musique d'ambiance tendue : nappe grave en boucle (16 s).
    d = 17.0
    tt = t(d)
    pad = np.zeros_like(tt)
    for f, a in [(55, 0.5), (82.4, 0.3), (110, 0.25), (130.8, 0.12), (164.8, 0.08)]:
        pad += a * np.sin(2 * np.pi * f * tt + 0.5 * np.sin(2 * np.pi * 0.07 * tt * f / 55))
    pad *= 0.6 + 0.4 * np.sin(2 * np.pi * tt / 8.5) ** 2
    pulse = np.sin(2 * np.pi * 41 * tt) * (np.mod(tt, 1.0) < 0.12) * np.exp(-np.mod(tt, 1.0) * 18)
    save(out, "music_tension", loop(lp_fast(pad, 800) + pulse * 0.6), 0.4)
    # Musique du menu : nappe plus douce.
    pad2 = np.zeros_like(tt)
    for f, a in [(73.4, 0.4), (110, 0.3), (146.8, 0.2), (174.6, 0.12), (220, 0.06)]:
        pad2 += a * np.sin(2 * np.pi * f * tt + 0.3 * np.sin(2 * np.pi * 0.05 * tt))
    pad2 *= 0.55 + 0.45 * np.sin(2 * np.pi * tt / 8.5) ** 2
    save(out, "music_menu", loop(lp_fast(pad2, 1200)), 0.35)
    # Porte du hangar / van qui démarre.
    d = 2.5
    tt = t(d)
    n = len(tt)
    eng = np.sin(2 * np.pi * (40 + 25 * np.minimum(tt, 1.2)) * tt) * 0.5
    eng = np.sign(eng) * np.abs(eng) ** 0.5
    eng = lp_fast(eng + lp_fast(noise(d), 300) * 0.5, 600) * env(n, 0.2, 2.4)
    save(out, "van_start", eng, 0.6)


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else "game/assets/sfx")
