"""Genera todos los sonidos y la música del juego (solo biblioteca estándar).
Uso: python tools/make_audio.py [sfx|title|fight]   (sin argumento: todo)"""
import array, math, os, random, sys, wave

R = 22050
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "audio")
sin, exp, pi, tau = math.sin, math.exp, math.pi, 2 * math.pi


def save(name, s, peak=0.85, retro=True):
    if retro:  # banda estrecha y algo de saturación: suena a altavoz antiguo
        lo = hi = 0.0
        out = []
        for x in s:
            lo += 0.52 * (x - lo)
            hi += 0.014 * (lo - hi)
            out.append(math.tanh((lo - hi) * 1.3))
        s = out
    m = max(1e-6, max(abs(x) for x in s))
    a = array.array("h", (int(x / m * peak * 32767) for x in s))
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(R); w.writeframes(a.tobytes())
    print(name, "%.2fs" % (len(a) / R))


def mix(*parts):
    n = max(int(o * R) + len(p) for p, g, o in parts)
    out = [0.0] * n
    for p, g, o in parts:
        k = int(o * R)
        for i, x in enumerate(p):
            out[k + i] += x * g
    return out


def noise(d, f0, f1, decay, res=0.35, attack=0.004):
    """Ruido por un filtro de estado variable con barrido de frecuencia."""
    n = int(d * R); lo = bp = 0.0; out = []
    for i in range(n):
        t = i / R; u = i / n
        f = 2 * sin(pi * min(0.24, (f0 * (f1 / f0) ** u) / R))
        hp = random.uniform(-1, 1) - lo - res * bp
        bp += f * hp; lo += f * bp
        out.append(bp * min(1, t / attack) * exp(-t * decay))
    return out


def tone(d, f0, f1, decay, harm=(1.0,), attack=0.003, vib=0.0):
    n = int(d * R); ph = 0.0; out = []
    for i in range(n):
        t = i / R; u = i / n
        ph += tau * f0 * (f1 / f0) ** u * (1 + vib * sin(tau * 6 * t)) / R
        out.append(sum(h * sin(ph * (k + 1)) for k, h in enumerate(harm)) * min(1, t / attack) * exp(-t * decay))
    return out


def bell(f, d, decay):
    return mix(*[(tone(d, f * r, f * r, decay * (1 + k * 0.5)), 1 / (k + 1), 0) for k, r in enumerate((1, 2.01, 2.76, 5.4))])


def sfx():
    whoosh = lambda d, a, b, dec: noise(d, a, b, dec, 0.3, d * 0.25)
    save("light", whoosh(0.13, 1500, 3200, 14))
    save("slash", whoosh(0.20, 1200, 4200, 10))
    save("heavy", mix((whoosh(0.30, 700, 3000, 8), 1, 0), (tone(0.25, 180, 70, 12), 0.25, 0)))
    save("huge", mix((whoosh(0.42, 350, 1900, 6), 1, 0), (tone(0.38, 120, 42, 8, (1, .4)), 0.5, 0.02)))
    save("hit1", mix((noise(0.12, 2600, 500, 30), 1, 0), (tone(0.14, 260, 90, 24), 0.8, 0)))
    save("hit2", mix((noise(0.18, 2200, 300, 22), 1, 0), (tone(0.22, 210, 55, 16, (1, .3)), 1.0, 0)))
    save("hit3", mix((noise(0.30, 1900, 180, 13), 1, 0), (tone(0.36, 170, 36, 10, (1, .4, .2)), 1.3, 0), (noise(0.08, 5000, 3000, 40), .7, 0)))
    save("block", mix((bell(1240, 0.22, 20), 0.6, 0), (noise(0.07, 3800, 1500, 45), 1, 0)))
    save("cast_light", mix((bell(660, .5, 8), .5, 0), (bell(880, .5, 8), .5, .05), (bell(1320, .6, 7), .5, .10), (whoosh(.3, 1500, 5000, 8), .4, .05)))
    save("cast_dark", mix((tone(.6, 95, 48, 5, (1, .6, .5, .3), .03, .05), 1, 0), (noise(.55, 220, 900, 6, .15, .1), 1.2, 0)))
    save("zap_light", mix((bell(1568, .3, 14), .6, 0), (bell(2093, .3, 16), .4, .03)))
    save("zap_dark", mix((tone(.35, 140, 50, 10, (1, .7, .6, .4)), 1, 0), (noise(.3, 700, 150, 12, .15), 1, 0)))
    chord = [(tone(1.35, f, f * 1.01, 1.6, (1, .4, .25, .1), .05, .006), .5, 0) for f in (392, 494, 587, 784)]
    save("beam", mix((noise(1.3, 900, 2600, 1.6, .25, .05), .6, 0), *chord))
    save("maw", mix((tone(1.3, 70, 38, 1.8, (1, .7, .6, .5, .3), .04, .09), 1.2, 0), *[(noise(.16, 1400, 200, 20), 1, .28 + k * .18) for k in range(5)]))
    save("super", mix((tone(.7, 110, 880, 2, (1, .5, .3)), .5, 0), (bell(440, .9, 4), .6, .1), (noise(.7, 400, 6000, 3, .3, .3), .5, 0)))
    save("ink", mix((tone(.16, 700, 120, 14, (1, .3)), 1, 0), (noise(.35, 500, 2800, 9, .3), .8, .05)))
    save("jump", tone(.16, 240, 620, 12, (1, .2)))
    save("dash", whoosh(.22, 900, 2600, 10))
    save("land", mix((tone(.14, 130, 48, 22), 1, 0), (noise(.10, 700, 200, 30), .6, 0)))
    save("ko", mix((noise(1.0, 1800, 90, 4), 1, 0), (tone(1.2, 130, 28, 3, (1, .5, .3)), 1.5, 0), (bell(196, 1.4, 3), .8, .05)))
    save("bell", mix((bell(784, .9, 5), 1, 0), (bell(784, .9, 5), 1, .16)))
    save("ui_move", tone(.06, 520, 640, 30, (1, .3)))
    ok = mix((bell(660, .25, 14), .7, 0), (bell(990, .3, 12), .7, .07))
    save("whip", mix((noise(.10, 900, 5200, 6, .3, .06), .7, 0), (noise(.09, 5200, 2200, 42), 1.3, .09)))
    save("net", mix((noise(.28, 700, 2400, 9, .3, .08), 1, 0), *[(noise(.05, 3000, 1500, 60), .5, .06 + k * .045) for k in range(4)]))
    drops = [(tone(.13, 420 + 170 * k, 900 + 260 * k, 20, (1, .2)), .45, .03 + .045 * k) for k in range(4)]
    save("splash", mix((noise(.42, 2600, 380, 8, .4), 1, 0), *drops))
    save("zap_water", mix((noise(.2, 1500, 400, 16, .3), .8, 0), (tone(.16, 320, 820, 16, (1, .3)), .7, 0)))
    save("cast_water", mix((noise(.5, 300, 1300, 5, .3, .15), 1, 0), *drops))
    save("wave", noise(1.3, 240, 1500, 1.8, .3, .45))
    buzz = lambda d, f, dec: [x * (1 if (i // 90) % 2 else .45) for i, x in enumerate(tone(d, f, f * .9, dec, (1, .8, .7, .6, .5, .4, .3)))]
    save("cast_volt", mix((noise(.34, 900, 5200, 7, .2, .08), .8, 0), (buzz(.34, 130, 6), .7, 0), (tone(.3, 500, 1900, 8, (1, .4)), .4, .04)))
    save("zap_volt", mix((buzz(.26, 118, 9), 1, 0), (noise(.24, 6000, 2500, 14, .3), .9, 0)))
    save("blink", mix((tone(.16, 1500, 300, 15, (1, .5, .3)), .8, 0), (noise(.18, 5000, 1200, 16, .3), 1, 0)))
    save("storm", mix((noise(1.5, 160, 90, 2.2, .3, .1), 2.2, 0), *[(buzz(.16, 110 + 12 * (k % 3), 14), .8, .15 + k * .13) for k in range(8)]))
    thud = lambda d, f, dec: tone(d, f, f * .4, dec, (1, .6, .35, .2))
    rubble = [(noise(.06, 1500 - 120 * k, 500, 45, .4), .7, .05 + k * .055) for k in range(6)]
    save("cast_earth", mix((thud(.4, 110, 8), 1.2, 0), (noise(.4, 260, 900, 7, .3, .08), 1, 0), *rubble))
    save("zap_earth", mix((thud(.28, 150, 13), 1.2, 0), (noise(.12, 2200, 500, 26), .9, 0), *rubble))
    save("quake", mix((thud(.7, 80, 4.5), 1.6, 0), (noise(.7, 420, 120, 5, .35), 1.6, 0), *rubble))
    save("charge", mix((tone(.3, 170, 340, 7, (1, .5, .3)), 1, 0), (bell(420, .35, 11), .35, .05)))
    clink = lambda f, g, at: (mix((bell(f, .12, 34), .8, 0), (noise(.03, 6000, 3500, 70, .4), .6, 0)), g, at)
    save("chain", mix(*[clink(1500 + 310 * (k * 5 % 7), .8 - .06 * k, .012 + k * .034) for k in range(8)]))
    clack = lambda f, g, at: (tone(.07, f, f * .92, 42, (1, 0, .5, .25)), g, at)
    save("bones", mix(*[clack(f, .9, k * .062) for k, f in enumerate([620, 780, 700, 930, 830, 1110])]))
    save("cast_soul", mix((tone(.6, 210, 330, 3.2, (1, .3, .12), .12, .02), 1, 0), (tone(.6, 316, 492, 3.6, (1, .2), .14, .025), .6, .05), (noise(.5, 700, 1500, 5, .15, .12), .35, 0)))
    save("zap_soul", mix((tone(.3, 520, 210, 9, (1, .4, .2), .004, .03), 1, 0), (noise(.2, 1400, 700, 14, .2), .5, 0)))
    save("order", mix(clink(1900, 1, 0), clink(2400, .9, .05), (tone(.22, 160, 90, 12, (1, .5, .3)), .8, .02)))
    save("cast_fire", mix((noise(.5, 420, 1900, 6, .25, .06), 1.3, 0), (noise(.4, 180, 420, 7, .3, .03), 1.2, .03), (tone(.3, 95, 60, 9), .6, 0)))
    save("zap_fire", mix((noise(.26, 2600, 500, 13, .3), 1, 0), (tone(.2, 140, 60, 15), .7, 0), *[(noise(.03, 3500, 2000, 80, .4), .5, .05 + k * .045) for k in range(4)]))
    save("trapeze", mix((tone(.12, 340, 420, 14, (1, .5, .3), .01), .5, 0), (noise(.4, 500, 1500, 6, .2, .12), .8, .02), (bell(900, .2, 16), .25, 0)))
    save("cannon", mix((thud(.8, 120, 5), 1.7, 0), (noise(.6, 900, 160, 7, .4), 1.5, 0)))
    save("sway", mix((noise(.3, 700, 2600, 9, .25, .08), 1, 0), (noise(.2, 3500, 1800, 14, .3), .4, .1)))
    save("kiai", mix((tone(.2, 620, 430, 12, (1, .7, .5, .3), .008, .03), .8, 0), (noise(.09, 3800, 1200, 40, .5), 1.1, 0), (thud(.25, 170, 14), 1.1, 0)))
    save("zap_petal", mix((bell(1180, .32, 13), .6, 0), (bell(1770, .24, 16), .35, .03), (noise(.12, 5200, 2600, 28, .3), .6, 0)))
    pluck = lambda f, d=.5, k=8: tone(d, f, f * .995, k, (1, .6, .45, .3, .2, .12), .002)
    save("pluck", mix((pluck(294), 1, 0), (pluck(440), .8, .035), (pluck(587), .7, .07), (noise(.05, 4200, 2000, 60, .4), .5, 0)))
    save("zap_thread", mix((pluck(740, .3, 14), 1, 0), (pluck(1110, .22, 18), .5, .025), (noise(.07, 5000, 2600, 45, .3), .5, 0)))
    save("zap_wood", mix(clack(520, 1, 0), clack(790, .7, .035), (thud(.14, 190, 24), .8, 0)))
    save("order_doll", mix(clack(700, .8, 0), clack(940, .8, .06), (tone(.2, 420, 780, 10, (1, .4), .01), .45, .03)))
    save("doll_break", mix((thud(.4, 130, 10), 1.3, 0), *[clack(f, .9 - k * .06, .02 + k * .07) for k, f in enumerate([540, 860, 640, 980, 720, 1150, 830, 600])]))
    save("boing", mix((tone(.45, 180, 420, 6, (1, .5, .3), .004, .09), 1, 0), clack(900, .5, 0)))
    save("gala", mix(*[(pluck(f, .6, 6), .75, k * .055) for k, f in enumerate([220, 262, 330, 440, 523, 659, 880])]))
    save("cut", mix((noise(.05, 6000, 1500, 45, .5), 1.2, 0), clack(1400, .7, 0), (tone(.12, 1900, 500, 22, (1, .4)), .5, .02)))
    save("projector", mix(*[clack(700 + 120 * (k % 2), .8 - .03 * k, k * .055) for k in range(18)]))
    save("card", mix((noise(.12, 3200, 6500, 20, .35, .01), 1.2, 0), clack(2100, .35, 0)))
    save("shuffle", mix(*[(noise(.035, 4200 + 250 * k, 2600, 70, .4), .9 - .03 * k, k * .021) for k in range(16)]))
    save("dice", mix(*[clack(1500 + 420 * (k * 3 % 4), .9 - .1 * k, d) for k, d in enumerate([0, .05, .12, .17, .25, .31])]))
    save("zap_luck", mix((bell(1318, .3, 12), .6, 0), (bell(1976, .26, 14), .45, .04), clack(2400, .4, 0)))
    save("jackpot", mix(*[(bell(f, .5, 7), .5, k * .06) for k, f in enumerate([1047, 1319, 1568, 2093, 1568, 2093, 2637])]))
    save("slots", mix(*[clack(520 + 60 * (k % 3), .7, k * .045) for k in range(12)], (bell(1568, .5, 7), .5, .55)))
    save("voz", mix((tone(.085, 250, 215, 26, (1, .7, .5, .35, .2), .006), 1, 0)))
    # Misiva: silbido con dos dedos, ladrido, papel y corneta de postas
    save("whistle", mix((tone(.16, 1500, 2300, 3, (1, .08), .012, .004), .8, 0), (tone(.30, 2350, 1750, 5, (1, .08), .012, .01), 1, .17), (noise(.46, 3000, 2800, 5, .15, .02), .12, 0)))
    save("bark", mix((tone(.13, 520, 330, 17, (1, .9, .7, .55, .4, .25), .006), 1, 0), (noise(.10, 1700, 800, 26, .5), .7, 0), (tone(.10, 610, 380, 22, (1, .8, .6, .4), .005), .7, .15), (noise(.07, 1800, 900, 34, .5), .4, .15)))
    save("zap_paper", mix((noise(.05, 6500, 3500, 50, .5), 1, 0), (noise(.09, 3800, 5600, 28, .4, .01), .8, .03), (thud(.1, 240, 30), .6, 0)))
    horn = lambda f, d: tone(d, f * .985, f, 1.6, (1, .85, .7, .5, .35, .22, .12), .02, .004)
    save("posthorn", mix((horn(392, .16), .8, 0), (horn(523, .16), .8, .15), (horn(659, .16), .8, .30), (horn(784, .75), 1, .45), (horn(659, .7), .4, .47)))
    # Escenarios vivos: tomatazo, gaviota asustada y el expreso que pasa
    save("splat", mix((noise(.10, 1500, 380, 24, .6), 1, 0), (tone(.09, 260, 90, 26, (1, .3)), .8, 0), (noise(.12, 900, 500, 22, .5, .01), .5, .05)))
    save("gull", mix((tone(.16, 1150, 1750, 7, (1, .5, .35, .2), .02), .8, 0), (tone(.20, 1700, 1050, 7, (1, .5, .35, .2), .02), .9, .17), (tone(.18, 1600, 1000, 8, (1, .5, .35, .2), .02), .7, .42)))
    track = [(noise(.05, 700, 300, 40, .5), .55, k * .23 + d) for k in range(9) for d in (0, .075)]
    save("train", mix((noise(2.2, 260, 420, 1.1, .3, .5), 1, 0), (tone(.5, 466, 460, 2, (1, .7, .5, .3), .03), .22, .1), (tone(.5, 587, 580, 2, (1, .7, .5, .3), .03), .22, .1), *track))
    save("ui_ok", ok)


NOTE = {n: i for i, n in enumerate("C C# D D# E F F# G G# A A# B".split())}
def hz(n):
    return 440 * 2 ** ((NOTE[n[:-1]] + 12 * int(n[-1]) - 57) / 12)


class Song:
    def __init__(self, bpm, bars):
        self.b = 60 / bpm; self.n = int(bars * 4 * self.b * R); self.s = [0.0] * self.n; self.memo = {}
    def put(self, beat, key, make, g):
        # Corcheas con swing: la segunda mitad del pulso se retrasa
        fr = beat % 1; beat = int(beat) + (fr / .5 * .66 if fr <= .5 else .66 + (fr - .5) / .5 * .34)
        if key not in self.memo: self.memo[key] = make()
        k = int(beat * self.b * R)
        for i, x in enumerate(self.memo[key]):
            self.s[(k + i) % self.n] += x * g  # la cola da la vuelta: bucle sin corte
    def bass(self, beat, n, g=.55): self.put(beat, "b" + n, lambda: tone(.34, hz(n), hz(n) * .995, 6, (1, .5, .22, .1), .006), g)
    def horn(self, beat, n, d=.3, g=.12): self.put(beat, "h%s%s" % (n, d), lambda: tone(d + .1, hz(n) * .985, hz(n), 3.2 / (d + .1), (1, .75, .6, .42, .3, .2), .018, .004), g)
    def keys(self, beat, n, g=.13): self.put(beat, "k" + n, lambda: tone(.4, hz(n), hz(n), 8, (1, .35, .15, .1), .003), g)
    def ride(self, beat, g=.13): self.put(beat, "r", lambda: noise(.16, 7000, 6500, 22, .5), g)
    def brush(self, beat, g=.22): self.put(beat, "s", lambda: noise(.13, 2100, 1500, 26, .7), g)
    def kick(self, beat, g=.5): self.put(beat, "o", lambda: tone(.16, 105, 44, 18), g)


CH = {"Dm": "D2 F2 A2 B2|F3 A3 B3 D4", "Gm": "G2 A#2 D2 E2|G3 A#3 D4 E4", "Bb": "A#2 D2 F2 G#2|F3 G#3 A#3 D4",
      "A7": "A2 C#2 E2 G2|G3 A#3 C#4 E4", "Em": "E2 G2 A#2 D2|G3 A#3 D4 E4"}


def song(name, bpm, prog, melody, drive):
    s = Song(bpm, len(prog))
    for b, ch in enumerate(prog):
        low, high = [x.split() for x in CH[ch].split("|")]
        nxt = CH[prog[(b + 1) % len(prog)]].split()[0]
        walk = [low[0], low[1], low[2], low[3] if nxt == low[0] else low[2]]
        for k in range(4):
            s.bass(b * 4 + k, walk[k])
            s.ride(b * 4 + k)
            if k % 2: s.ride(b * 4 + k + .5, .09); s.brush(b * 4 + k, .15 + .1 * drive)
            if drive or k == 0: s.kick(b * 4 + k, .42 if k % 2 == 0 else .2)
        for at in ([1.5, 3.5] if b % 2 == 0 else [0, 2.5]):
            for n in high: s.keys(b * 4 + at, n)
        if drive and b % 4 == 3:
            for n in high: s.horn(b * 4 + 3.5, n[:-1] + str(int(n[-1]) + 1), .18, .09)
    for beat, n, d in melody: s.horn(beat, n, d, .2)
    save("music_" + name, s.s, .8)


def fight():
    prog = "Dm Dm Gm A7 Dm Bb Em A7 Gm Gm Dm Dm Bb A7 Dm A7".split()
    a = [(0, "D5", .2), (.5, "F5", .2), (1, "A5", .45), (2.5, "G#5", .2), (3, "A5", .3), (4, "F5", .2), (4.5, "D5", .45), (6.5, "C5", .2), (7, "D5", .5)]
    c = [(8, "A#4", .2), (8.5, "D5", .2), (9, "G5", .45), (10.5, "F5", .2), (11, "E5", .3), (12, "C#5", .2), (12.5, "E5", .2), (13, "G5", .3), (14, "A#5", .3), (15, "A5", .5)]
    d = [(16, "A5", .2), (16.5, "A5", .2), (17.5, "F5", .3), (18.5, "D5", .4), (20, "G#5", .3), (21, "F5", .3), (22, "D5", .5), (24, "E5", .2), (24.5, "G5", .2), (25, "A#5", .4), (26.5, "G5", .2), (28, "A5", .3), (29, "G5", .2), (29.5, "E5", .2), (30, "C#5", .6)]
    e = [(32, "D5", .5), (33.5, "A#4", .3), (35, "G4", .3), (36, "A#4", .2), (36.5, "D5", .2), (37, "G5", .7), (40, "F5", .5), (41.5, "D5", .3), (43, "A4", .3), (44, "D5", .2), (44.5, "F5", .2), (45, "A5", .7),
         (48, "A#5", .3), (49, "G#5", .3), (50, "F5", .3), (51, "D5", .3), (52, "C#5", .3), (53, "E5", .3), (54, "G5", .3), (55, "A#5", .3), (56, "A5", .2), (56.5, "A5", .2), (57.5, "D5", .7), (60, "E5", .2), (60.5, "C#5", .2), (61, "A4", .5)]
    song("fight", 196, prog, a + c + d + e, 1)


def title():
    prog = "Dm Dm Bb A7 Gm Dm Em A7".split()
    m = [(0, "A4", .6), (1.5, "D5", .3), (2, "F5", .8), (4.5, "E5", .3), (5, "D5", .8), (8, "D5", .5), (9.5, "F5", .3), (10, "G#5", .8), (12, "G5", .4), (13, "E5", .4), (14, "C#5", .8),
         (16, "D5", .5), (17.5, "A#4", .3), (18, "G4", .8), (20, "A4", .5), (21.5, "D5", .3), (22, "F5", .8), (24, "G5", .4), (25, "E5", .4), (26, "A#4", .7), (28, "A4", .4), (29.5, "C#5", .3), (30, "E5", .8)]
    song("title", 112, prog, m, 0)


if __name__ == "__main__":
    random.seed(7)
    what = sys.argv[1:] or ["sfx", "title", "fight"]
    for w in what: {"sfx": sfx, "title": title, "fight": fight}[w]()
