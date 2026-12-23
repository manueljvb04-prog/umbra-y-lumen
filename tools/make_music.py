"""Compone la música de cada escenario (solo biblioteca estándar).
Uso: python tools/make_music.py [castillo catedral ...]   (sin argumento: todas)

Notación: "D5:1 F5:.5 -:.5" = nota:pulsos, "-" es silencio, "D4+F4+A4:1" un acorde.
Si se cambia un tempo, hay que cambiarlo también en Sfx.BPM."""
import math, random, sys
from make_audio import R, bell, hz, mix, noise, save, tone

sin, exp, pi, tau = math.sin, math.exp, math.pi, 2 * math.pi


def seq(text):
    """[(pulso, [notas], duración)], duración total"""
    at = 0.0; out = []
    for w in text.replace("|", " ").split():
        n, d = w.split(":"); d = float(d)
        if n != "-": out.append((at, n.split("+"), d))
        at += d
    return out, at


# --- Instrumentos: (frecuencia, segundos) -> muestras -------------------------

def brass(f, d): return tone(d + .08, f * .988, f, 2.2 / (d + .1), (1, .8, .62, .45, .3, .2, .12), .02, .004)
def flute(f, d): return mix((tone(d + .12, f, f, 1.6 / (d + .2), (1, .22, .06), .05, .009), 1, 0), (noise(d + .05, f * 2, f * 2, 3, .2, .05), .10, 0))
def reed(f, d): return tone(d + .06, f, f, .9 / (d + .2), (1, .55, .7, .35, .4, .2, .2), .03, .005)
def organ(f, d):
    n = int((d + .1) * R); out = []
    for i in range(n):
        t = i / R; env = min(1, t / .02) * min(1, (n - i) / (R * .08))
        out.append(env * (sin(tau * f * t) + .6 * sin(tau * f * 2 * t) + .35 * sin(tau * f * 3 * t) + .3 * sin(tau * f * 4 * t) + .3 * sin(tau * f * .5 * t) + .12 * sin(tau * f * 8 * t)))
    return out
def pluck(f, d=.5): return tone(.55, f, f * .998, 7, (1, .6, .45, .3, .2, .12), .002)
def koto(f, d=.5): return mix((tone(.8, f * 1.012, f, 5, (1, .75, .3, .4, .15, .2), .002), 1, 0), (noise(.03, 3500, 2000, 90, .4), .5, 0))
def bones(f, d=.3): return mix((tone(.22, f, f, 19, (1, .1, .5, .05, .2), .001), 1, 0), (noise(.02, 5200, 3000, 120, .4), .35, 0))
def box(f, d=.5): return mix((tone(.7, f * 2, f * 2, 6, (1, .05, .25), .001), .8, 0), (tone(.25, f * 6.3, f * 6.3, 16), .18, 0))
def steam(f, d): return mix((tone(d + .05, f, f, .8 / (d + .2), (1, .12, .3, .05, .1), .015, .013), 1, 0), (noise(d + .03, f * 3, f * 3, 2, .3, .02), .12, 0))
def theremin(f, d): return tone(d + .12, f * .96, f, 1.0 / (d + .2), (1, .4, .18, .08), .05, .016)
def buzz(f, d): return [max(-.7, min(.7, x * 1.6)) for x in tone(d + .04, f, f, 2.2 / (d + .1), (1, .5, .33, .25, .2, .17, .14), .004)]
def tuba(f, d=.3): return tone(.3, f * 1.01, f, 7, (1, .7, .35, .18, .08), .012)
def upright(f, d=.3): return tone(.36, f, f * .995, 6, (1, .5, .22, .1), .006)
def sub(f, d=.3): return tone(.6, f * 1.04, f, 4, (1, .35, .1), .01)
def stab(f, d=.2): return tone(.3, f, f, 11, (1, .4, .2, .12), .003)

def kick(): return tone(.17, 110, 44, 17)
def taiko(): return mix((tone(.5, 98, 58, 7, (1, .35)), 1, 0), (noise(.05, 900, 300, 50, .5), .5, 0))
def tom(f): return lambda: mix((tone(.26, f * 1.25, f, 12, (1, .3)), 1, 0), (noise(.03, 2000, 800, 80, .5), .25, 0))
def snare(): return mix((noise(.13, 2600, 1700, 24, .7), 1, 0), (tone(.08, 220, 170, 30), .4, 0))
def tick(): return noise(.05, 7500, 7000, 60, .5)
def ride(): return noise(.16, 7000, 6500, 22, .5)
def crash(): return noise(.9, 6500, 4200, 5, .6)
def clap(): return mix(*[(noise(.09, 1900, 1400, 34, .5), 1, k * .011) for k in range(3)])
def block(f): return lambda: tone(.07, f, f * .97, 45, (1, .3, .4), .001)
def chime(f): return lambda: bell(f, 1.6, 2.2)


class Tune:
    def __init__(self, bpm, beats, swing=.5):
        self.b = 60 / bpm; self.beats = beats; self.swing = swing
        self.n = int(beats * self.b * R); self.s = [0.0] * self.n; self.memo = {}

    def put(self, beat, key, make, g):
        fr = beat % 1; whole = int(beat)
        fr = fr / .5 * self.swing if fr <= .5 else self.swing + (fr - .5) / .5 * (1 - self.swing)
        if key not in self.memo: self.memo[key] = make()
        k = int((whole + fr) * self.b * R); s = self.s; n = self.n
        for i, x in enumerate(self.memo[key]):
            s[(k + i) % n] += x * g          # la cola da la vuelta: bucle sin corte

    def play(self, inst, text, g, start=0.0, legato=.85, octave=0):
        notes, total = seq(text)
        for at, names, d in notes:
            sec = d * self.b * legato
            for n in names:
                self.put((start + at) % self.beats, (inst.__name__, n, octave, round(sec, 3)), lambda: inst(hz(n) * 2 ** octave, sec), g)
        return total

    def loop(self, inst, text, g, legato=.85, octave=0):
        """Repite un patrón hasta llenar la pieza."""
        total = seq(text)[1]; at = 0.0
        while at < self.beats - 1e-6:
            self.play(inst, text, g, at, legato, octave); at += total

    def hits(self, make, name, pattern, step, g, start=0.0, end=None):
        """Percusión: 'x..o' con x fuerte y o suave; cada signo dura step pulsos."""
        at = start; i = 0; end = end or self.beats
        while at < end - 1e-6:
            c = pattern[i % len(pattern)]
            if c in "xo": self.put(at, name, make, g * (1 if c == "x" else .5))
            i += 1; at += step

    def done(self, name):
        # Todas al mismo volumen percibido, sea cual sea su orquesta
        rms = math.sqrt(sum(x * x for x in self.s) / self.n)
        save("music_" + name, [x * .30 / rms for x in self.s], .8)


def check(name, beats, *parts):
    for i, p in enumerate(parts):
        t = seq(p)[1]
        assert abs(t - beats) < 1e-3, "%s, parte %d: %.2f pulsos y no %d" % (name, i, t, beats)


# --- Castillo: marcha heroica en re mayor -------------------------------------

def castillo():
    t = Tune(152, 64)
    A = "D5:.75 D5:.25 A4:1 D5:.75 E5:.25 F#5:1 | G5:.75 F#5:.25 E5:1 A5:2 | B5:.75 A5:.25 G5:.5 F#5:.5 E5:1 F#5:1 | D5:.75 E5:.25 C#5:.5 B4:.5 A4:2"
    A2 = "D5:.75 D5:.25 A4:1 D5:.75 E5:.25 F#5:1 | G5:.75 A5:.25 B5:1 D6:2 | B5:.5 A5:.5 G5:.5 E5:.5 F#5:.5 D5:.5 C#5:1 | D5:.75 A4:.25 D5:1 D5:2"
    B = "B4:1.5 C#5:.5 D5:1 B4:1 | F#5:1.5 E5:.5 D5:2 | G5:1.5 F#5:.5 E5:1 D5:1 | E5:1 F#5:.5 G5:.5 A5:2"
    B2 = "B5:1.5 A5:.5 G5:1 F#5:1 | G5:1 E5:1 B4:2 | A4:.5 B4:.5 C#5:.5 D5:.5 E5:.5 F#5:.5 G5:.5 E5:.5 | A5:.75 A5:.25 A5:.5 G5:.5 F#5:1 E5:1"
    check("castillo", 16, A, A2, B, B2)
    for i, p in enumerate((A, A2, B, B2)): t.play(brass, p, .20, i * 16, .7)
    t.play(brass, "F#4:2 A4:2 | B4:2 E4:2 | G4:2 A4:2 | F#4:2 E4:2 | F#4:2 A4:2 | B4:2 G4:2 | G4:2 A4:2 | F#4:4", .09)
    t.play(flute, "- :0 F#5:4 | D5:4 | B4:4 | C#5:4 | D5:4 | B4:4 | E5:4 | C#5:4".replace("- :0 ", ""), .11, 32)
    t.play(tuba, "D2:1 A2:1 D2:1 A2:1 | G2:1 D2:1 A2:1 E2:1 | G2:1 D2:1 E2:1 A2:1 | D2:1 F#2:1 A2:1 A2:1 | D2:1 A2:1 D2:1 A2:1 | G2:1 D2:1 B2:1 G2:1 | E2:1 A2:1 D2:1 A2:1 | D2:1 A2:1 D2:2"
           " | B2:1 F#2:1 B2:1 F#2:1 | B2:1 F#2:1 D2:1 F#2:1 | G2:1 D2:1 G2:1 D2:1 | A2:1 E2:1 A2:1 E2:1 | G2:1 D2:1 G2:1 D2:1 | E2:1 B2:1 E2:1 B2:1 | A2:1 E2:1 A2:1 E2:1 | A2:1 E2:1 A2:1 C#2:1", .42)
    t.hits(snare, "s", "x.oox.x.x.ooxoxo", .25, .17); t.hits(kick, "k", "x.x.", 1, .5)
    for b in (0, 32): t.put(b, "c", crash, .13)
    t.done("castillo")


# --- Catedral: órgano y campanas en do menor ----------------------------------

def catedral():
    t = Tune(138, 64)
    run = lambda a, b, c, d: " ".join("%s:.25" % n for n in (a, b, c, b, d, b, c, b) * 2)
    prog = [("C4", "D#4", "G4", "C5"), ("C4", "D#4", "G#4", "C5"), ("C4", "F4", "G#4", "C5"), ("B3", "D4", "G4", "B4"),
            ("C4", "D#4", "G4", "C5"), ("C#4", "F4", "G#4", "C#5"), ("B3", "D4", "F4", "G4"), ("C4", "D#4", "G4", "C5")]
    for b, ch in enumerate(prog * 2): t.play(organ, run(*ch), .055, b * 4, .8)
    M = "G5:1.5 F5:.5 D#5:1 D5:1 | C5:2 D#5:2 | F5:1.5 D#5:.5 D5:1 C5:1 | B4:3 G4:1"
    M2 = "C5:1 D5:1 D#5:1 G5:1 | G#5:2 F5:2 | D5:1 F5:1 B4:1 D5:1 | C5:4"
    N = "C6:1 B5:.5 C6:.5 G5:2 | G#5:1 G5:.5 G#5:.5 D#5:2 | F5:.5 G5:.5 G#5:.5 F5:.5 C6:1 G#5:1 | G5:1 F5:1 D5:1 B4:1"
    N2 = "D#5:.5 F5:.5 G5:1 C6:2 | C#6:1.5 C6:.5 G#5:2 | G5:.5 G#5:.5 G5:.5 F5:.5 D5:1 B4:1 | C5:3 -:1"
    check("catedral", 16, M, M2, N, N2)
    for i, p in enumerate((M, M2, N, N2)): t.play(organ, p, .13, i * 16, .92)
    bass = "C2:1.5 C2:.5 G2:1 C2:1 | G#2:1.5 G#2:.5 D#2:1 G#2:1 | F2:1.5 F2:.5 C2:1 F2:1 | G2:1.5 G2:.5 D2:1 G2:1 | C2:1.5 C2:.5 G2:1 C2:1 | C#2:1.5 C#2:.5 G#2:1 C#2:1 | G2:1.5 G2:.5 D2:1 G2:1 | C2:1 D#2:1 G2:1 B2:1"
    t.loop(sub, bass, .46)
    for b, f in ((0, 262), (12, 196), (28, 262), (32, 392), (44, 196), (60, 262)): t.put(b, "ch%d" % f, chime(f), .22)
    t.hits(kick, "k", "x..x..x.", .5, .45); t.hits(snare, "s", "..x...xo", .5, .15); t.hits(tick, "t", "o", .5, .10)
    t.done("catedral")


# --- Muelle: jiga marinera, compás de 6/8 (pulso = corchea con puntillo... de 3) ---

def muelle():
    # Cada pulso son tres corcheas de 1/3
    q = 1 / 3
    t = Tune(126, 48)
    def jig(s): return " ".join("%s:%.6f" % (w.split("*")[0], q * int(w.split("*")[1]) if "*" in w else q) for w in s.replace("|", " ").split())
    A = jig("A4*2 B4 C5*2 D5 | E5*2 E5 E5 D5 C5 | D5*2 G4 G4 A4 B4 | C5*2 B4 A4*3 | A4*2 B4 C5*2 D5 | E5*2 A5 A5 G5 E5 | F5*2 E5 D5 C5 B4 | A4*3 A4*3")
    B = jig("C6*2 B5 A5*2 G5 | A5*2 E5 E5*3 | F5*2 G5 A5 G5 F5 | E5*3 C5*3 | D5*2 E5 F5 E5 D5 | C5*2 E5 A5*3 | B4*2 C5 D5 C5 B4 | E5*3 E5 D5 B4")
    C = jig("C5*2 E5 A5*2 E5 | C6 B5 A5 G5*3 | F5 A5 F5 E5 G5 E5 | D5*3 B4*3 | C5*2 E5 A5*2 E5 | C6 B5 A5 B5*3 | A5 G5 E5 D5 C5 B4 | A4*3 A4*3")
    check("muelle", 16, A, B, C)
    t.play(reed, A, .12, 0, .8); t.play(flute, B, .15, 16, .85); t.play(reed, B, .06, 16, .8, -1); t.play(reed, C, .12, 32, .8); t.play(flute, C, .09, 32, .8)
    ch = {"Am": ("A2", "A3+C4+E4"), "G": ("G2", "G3+B3+D4"), "F": ("F2", "F3+A3+C4"), "C": ("C2", "G3+C4+E4"), "Dm": ("D2", "A3+D4+F4"), "E": ("E2", "G#3+B3+E4")}
    prog = "Am Am G Am Am Am Dm Am  F Am F C Dm Am G E  Am C F G Am F E Am".split()
    for b, c in enumerate(prog):
        lo, hi = ch[c]
        t.play(tuba, "%s:1 %s:1" % (lo, lo), .42, b * 2)
        for k in (2, 5): t.play(reed, "%s:.3" % hi, .045, b * 2 + k * q, .6)
    t.hits(kick, "k", "x..", q, .42); t.hits(clap, "c", "...x..", q, .16); t.hits(tick, "t", "xoo", q, .09)
    t.hits(block(880), "w", "..x..o", q, .10)
    t.done("muelle")


# --- Ciudad: electro-swing a toda máquina -------------------------------------

def ciudad():
    t = Tune(208, 96, .64)
    A = "E5:.5 G5:.5 B5:1 -:.5 A#5:.5 B5:1 | G5:.5 E5:.5 D5:1 E5:2 | E5:.5 G5:.5 B5:1 -:.5 D6:.5 B5:1 | A5:.5 A#5:.5 A5:.5 G5:.5 E5:2"
    A2 = "C6:.5 B5:.5 A5:1 -:.5 G5:.5 A5:1 | B5:.5 A5:.5 G5:1 E5:2 | F#5:.5 G5:.5 A5:.5 B5:.5 D#6:1 B5:1 | E6:1 -:.5 B5:.5 E5:2"
    B = "E6:3 D6:1 | C6:3 B5:1 | A5:2 C6:2 | B5:4"
    B2 = "A5:3 B5:1 | C6:2 E6:2 | D#6:2 F#5:2 | B5:3 -:1"
    C = "B4:.5 B4:.5 E5:.5 G5:.5 A#5:1 A5:1 | -:.5 G5:.5 E5:1 D5:.5 E5:.5 -:1 | B4:.5 B4:.5 E5:.5 G5:.5 B5:1 D6:1 | -:.5 B5:.5 A5:.5 G5:.5 E5:2"
    C2 = "A5:.5 A5:.5 -:.5 A5:.5 G5:1 E5:1 | C6:.5 C6:.5 -:.5 C6:.5 B5:1 G5:1 | A5:.5 B5:.5 C6:.5 A5:.5 F#5:.5 A5:.5 D#5:1 | E5:.5 G5:.5 B5:.5 D6:.5 E6:2"
    check("ciudad", 16, A, A2, B, B2, C, C2)
    for i, (p, inst, g) in enumerate(((A, buzz, .10), (A2, buzz, .10), (B, theremin, .15), (B2, theremin, .15), (C, buzz, .10), (C2, buzz, .10))): t.play(inst, p, g, i * 16, .8)
    ch = {"Em": ("E2", "G2", "B2", "D2", "G3+B3+D4+E4"), "Am": ("A2", "C3", "E2", "G2", "G3+A3+C4+E4"), "B7": ("B2", "D#2", "F#2", "A2", "A3+B3+D#4+F#4"), "C": ("C2", "E2", "G2", "B2", "G3+B3+C4+E4")}
    prog = "Em Em Em Em Am Em B7 Em  Em C Am B7 Am C B7 B7  Em Em Em Em Am C B7 Em".split()
    for b, c in enumerate(prog):
        v = ch[c]
        t.play(upright, " ".join(n + ":1" for n in v[:4]), .5, b * 4)
        for at in ((.5, 2.5) if b % 2 else (1.5, 3)): t.play(stab, v[4] + ":.4", .07, b * 4 + at)
    t.hits(kick, "k", "x", 1, .48); t.hits(clap, "c", ".x", 1, .2); t.hits(ride, "r", "xo", .5, .12); t.hits(snare, "s", ".......o", .5, .1)
    for b in (0, 32, 64): t.put(b, "cr", crash, .12)
    t.done("ciudad")


# --- Ladera: tambores y flauta pentatónica ------------------------------------

def ladera():
    t = Tune(116, 64)
    A = "A4:1.5 C5:.5 D5:1 E5:1 | G5:1 E5:.5 D5:.5 E5:2 | D5:1.5 C5:.5 A4:1 G4:1 | A4:3 -:1"
    A2 = "A5:1.5 G5:.5 E5:1 D5:1 | E5:.5 G5:.5 A5:1 G5:2 | E5:1 D5:.5 C5:.5 D5:1 G4:1 | A4:3 -:1"
    B = "C5:.5 C5:.5 D5:.5 E5:.5 -:.5 E5:.5 D5:1 | C5:.5 C5:.5 D5:.5 E5:.5 G5:2 | A5:.5 A5:.5 G5:.5 E5:.5 -:.5 D5:.5 E5:1 | D5:.5 C5:.5 A4:.5 G4:.5 A4:2"
    B2 = "E5:3 G5:1 | A5:2 C6:2 | A5:1 G5:1 E5:1 D5:1 | E5:.5 D5:.5 C5:.5 G4:.5 A4:2"
    check("ladera", 16, A, A2, B, B2)
    for i, (p, inst, g) in enumerate(((A, flute, .19), (A2, flute, .19), (B, bones, .20), (B2, flute, .19))): t.play(inst, p, g, i * 16, .9)
    t.play(flute, B, .10, 32, .8)
    # Coro grave de las estatuas
    for b, c in enumerate("A2+E3 A2+E3 G2+D3 A2+E3 A2+E3 C3+G3 G2+D3 A2+E3".split() * 2):
        t.play(reed, "%s:1.5 -:.5 %s:1.5 -:.5" % (c, c), .075, b * 4, .9)
    t.loop(bones, "A3:.5 E4:.5 A3:.25 C4:.25 E4:.5 G3:.5 D4:.5 A3:.25 C4:.25 D4:.5", .10)
    t.hits(taiko, "T", "x..x..x.", .5, .55); t.hits(tom(150), "a", "..x..x.o", .25, .24); t.hits(tom(210), "b", "o...x.xo", .25, .18)
    t.hits(tick, "t", "oxox", .25, .07); t.hits(clap, "c", "....x...", .5, .16)
    t.done("ladera")


# --- Cementerio: danza macabra, vals de huesos --------------------------------

def cementerio():
    t = Tune(188, 96)
    A = "D5:1 A5:1 G#5:1 | A5:1 F5:1 D5:1 | A#5:1 A5:1 G5:1 | A5:3 | G5:1 F5:1 E5:1 | F5:1 D5:1 A4:1 | A#4:1 C#5:1 E5:1 | D5:3"
    A2 = "D6:1 C#6:1 D6:1 | A5:1 F5:1 D5:1 | G5:.5 A5:.5 A#5:1 G5:1 | E5:3 | F5:1 E5:1 D5:1 | C#5:1 E5:1 A5:1 | G5:.5 F5:.5 E5:1 C#5:1 | D5:2 -:1"
    B = "F5:2 A5:1 | C6:2 A5:1 | A#5:2 G5:1 | E5:3 | D#5:2 G5:1 | A#5:2 G5:1 | A5:1 G5:1 F5:1 | E5:1 C#5:1 A4:1"
    B2 = "D5:.5 E5:.5 F5:.5 G5:.5 A5:1 | D6:1 A5:2 | C5:.5 D5:.5 D#5:.5 F5:.5 G5:1 | C6:1 G5:2 | A#4:.5 C5:.5 D5:.5 F5:.5 A#5:1 | A5:1 G5:1 E5:1 | C#5:.5 E5:.5 G5:.5 A5:.5 C#6:1 | D6:2 -:1"
    check("cementerio", 24, A, A2, B, B2)
    t.play(bones, A, .24, 0); t.play(bones, A2, .24, 24); t.play(theremin, B, .13, 48, .9); t.play(bones, B2, .24, 72)
    t.play(bones, B, .10, 48, .8, 1)
    ch = {"Dm": ("D2", "F3+A3+D4"), "Gm": ("G2", "G3+A#3+D4"), "A7": ("A2", "G3+C#4+E4"), "F": ("F2", "F3+A3+C4"), "Eb": ("D#2", "G3+A#3+D#4"), "Bb": ("A#2", "F3+A#3+D4"), "Cm": ("C2", "G3+C4+D#4")}
    prog = "Dm Dm Gm A7 A7 Dm A7 Dm  Dm Dm Gm A7 Dm A7 A7 Dm  F F Gm A7 Eb Eb Dm A7  Dm Dm Cm Cm Bb Gm A7 Dm".split()
    for b, c in enumerate(prog):
        lo, hi = ch[c]
        t.play(upright, lo + ":1", .55, b * 3); t.play(pluck, "%s:1 %s:1" % (hi, hi), .055, b * 3 + 1)
    t.hits(kick, "k", "x..", 1, .4); t.hits(block(1250), "w", ".xx.xo", 1, .13); t.hits(block(820), "v", "x....o", .5, .09); t.hits(tick, "t", "o", .5, .05)
    for b in (0, 48): t.put(b, "bell", chime(294), .24)
    t.done("cementerio")


# --- Circo: galop de calíope --------------------------------------------------

def circo():
    t = Tune(168, 64)
    A = "G5:.25 F#5:.25 F5:.25 E5:.25 D#5:.5 E5:.5 | C5:.5 E5:.5 G5:1 | A5:.25 G#5:.25 G5:.25 F#5:.25 F5:.5 A5:.5 | D5:.5 F5:.5 A5:1 | B5:.25 A#5:.25 A5:.25 G#5:.25 G5:.5 F5:.5 | D5:.5 B4:.5 G4:1 | C5:.5 D5:.5 E5:.5 F#5:.5 | G5:1 G4:1"
    A2 = "G5:.25 F#5:.25 F5:.25 E5:.25 D#5:.5 E5:.5 | C5:.5 E5:.5 G5:1 | A5:.25 G#5:.25 G5:.25 F#5:.25 F5:.5 A5:.5 | D6:.5 C6:.5 A5:1 | G5:.5 C6:.5 E6:.5 C6:.5 | D6:.5 B5:.5 G5:.5 B5:.5 | C6:.5 G5:.5 E5:.5 G5:.5 | C6:1 C5:1"
    B = "A5:1 E5:.5 A5:.5 | C6:1 A5:1 | G#5:1 E5:.5 G#5:.5 | B5:1 G#5:1 | A5:.5 B5:.5 C6:.5 A5:.5 | F5:.5 A5:.5 D5:1 | E5:.5 F5:.5 E5:.5 D#5:.5 | E5:2"
    B2 = "F5:1 C5:.5 F5:.5 | A5:1 F5:1 | E5:1 C5:.5 E5:.5 | G5:1 E5:1 | D5:.5 E5:.5 F5:.5 F#5:.5 | G5:.5 A5:.5 A#5:.5 B5:.5 | C6:.25 B5:.25 A#5:.25 A5:.25 G#5:.25 G5:.25 F#5:.25 F5:.25 | G5:1 G4:1"
    check("circo", 16, A, A2, B, B2)
    for i, p in enumerate((A, A2, B, B2)): t.play(steam, p, .17, i * 16, .7)
    t.play(brass, "C5:2 E5:2 F5:2 A5:2 G5:2 D5:2 E5:2 G5:2", .07, 0, .8, -1); t.play(brass, "A4:4 | B4:4 | C5:4 | B4:4 | A4:4 | G4:4 | A4:4 | B4:4", .10, 32, .9)
    ch = {"C": ("C2", "G2", "G3+C4+E4"), "Dm": ("D2", "A2", "A3+D4+F4"), "G7": ("G2", "D2", "G3+B3+F4"), "Am": ("A2", "E2", "A3+C4+E4"), "E7": ("E2", "B2", "G#3+D4+E4"), "F": ("F2", "C2", "A3+C4+F4")}
    prog = "C C Dm Dm G7 G7 C G7  C C Dm Dm C G7 C C  Am Am E7 E7 Am Dm E7 E7  F F C C Dm G7 C G7".split()
    for b, c in enumerate(prog):
        lo, fi, hi = ch[c]
        t.play(tuba, "%s:1 %s:1" % (lo, fi), .46, b * 2); t.play(stab, "-:.5 %s:.5 -:.5 %s:.5" % (hi, hi), .06, b * 2)
    t.hits(kick, "k", "x.", .5, .4); t.hits(snare, "s", ".x", .5, .15); t.hits(snare, "s", "oooo", .125, .12, 15.5, 16); t.hits(snare, "s", "oooo", .125, .12, 47.5, 48)
    for b in range(0, 64, 8): t.put(b, "cr", crash, .11)
    t.done("circo")


# --- Dojo: koto, flauta de bambú y taiko --------------------------------------

def dojo():
    t = Tune(126, 64)
    A = "D5:1 D#5:.5 D5:.5 A4:1 G4:1 | A4:1.5 A#4:.5 A4:2 | D5:.5 D#5:.5 G5:1 A5:1 G5:.5 D#5:.5 | D5:3 -:1"
    A2 = "A5:1 A#5:.5 A5:.5 G5:1 D#5:1 | D5:1.5 D#5:.5 D5:2 | G4:.5 A4:.5 A#4:1 D5:1 A4:1 | D4:3 -:1"
    B = "D6:3 A#5:1 | A5:3 G5:1 | A5:1 A#5:1 D6:1.5 A#5:.5 | A5:4"
    B2 = "G5:3 D#5:1 | D5:2 A5:2 | A#5:1 A5:.5 G5:.5 D#5:1 G5:1 | D5:4"
    check("dojo", 16, A, A2, B, B2)
    t.play(koto, A, .24); t.play(koto, A2, .24, 16); t.play(flute, B, .19, 32, .95); t.play(flute, B2, .19, 48, .95)
    t.play(koto, "D5:.25 A4:.25 D#5:.25 A4:.25 D5:.5 A4:.5 " * 16, .09, 32)
    bass = "D3:1 -:.5 A3:.5 D3:1 A3:1 | D3:1 -:.5 A3:.5 A#2:1 A2:1 | G2:1 -:.5 D3:.5 G2:1 D3:1 | D3:1 -:.5 A3:.5 D3:1 A2:1"
    t.loop(koto, bass, .22)
    t.hits(taiko, "T", "x.....x.x...x...", .5, .62); t.hits(tom(130), "a", "...x..x....xx.xo", .25, .22); t.hits(block(1500), "w", "....x.......x.x.", .25, .13)
    t.hits(tick, "t", "o.o.", .25, .05)
    for b in (0, 32): t.put(b, "g", lambda: mix((bell(147, 2.4, 1.6), 1, 0), (crash(), .2, 0)), .3)
    t.done("dojo")


# --- Teatro: tango travieso de caja de música ---------------------------------

def teatro():
    t = Tune(132, 64)
    A = "E5:.75 D#5:.25 E5:.5 A5:.5 C6:1 B5:1 | A5:.5 G#5:.5 A5:.5 B5:.5 E5:2 | F5:.75 E5:.25 F5:.5 A5:.5 D6:1 C6:1 | B5:.5 A5:.5 G#5:.5 F5:.5 E5:2"
    A2 = "E5:.75 D#5:.25 E5:.5 A5:.5 C6:1 E6:1 | D6:.5 C6:.5 B5:.5 A5:.5 F5:2 | E5:.5 F5:.5 G#5:.5 B5:.5 D6:.5 B5:.5 G#5:.5 E5:.5 | A5:.5 -:.5 E5:.5 -:.5 A4:2"
    B = "C6:1.5 B5:.5 A5:1 G5:1 | F5:.5 G5:.5 A5:1 F5:2 | B5:1.5 A5:.5 G5:1 F5:1 | E5:.5 F5:.5 G5:1 E5:2"
    B2 = "A5:1.5 G5:.5 F5:1 E5:1 | D5:.5 E5:.5 F5:.5 A5:.5 D6:2 | C6:.25 B5:.25 A5:.25 B5:.25 C6:.5 A5:.5 G#5:.5 B5:.5 E5:1 | A5:1 -:.5 E5:.5 G#5:1 B5:1"
    check("teatro", 16, A, A2, B, B2)
    t.play(box, A, .22); t.play(box, A2, .22, 16); t.play(reed, B, .13, 32, .8); t.play(reed, B2, .13, 48, .8); t.play(box, B, .09, 32, .8); t.play(box, B2, .09, 48, .8)
    ch = {"Am": ("A2", "E2", "A3+C4+E4"), "Dm": ("D2", "A2", "A3+D4+F4"), "E7": ("E2", "B2", "G#3+D4+E4"), "F": ("F2", "C2", "A3+C4+F4"), "C": ("C2", "G2", "G3+C4+E4"), "G": ("G2", "D2", "G3+B3+D4")}
    for b, c in enumerate("Am Am Dm E7  Am Dm E7 Am  C F G C  F Dm Am E7".split()):
        lo, fi, hi = ch[c]
        # Ritmo de habanera
        t.play(upright, "%s:1.5 %s:.5 %s:1 %s:1" % (lo, fi, lo, fi), .5, b * 4); t.play(pluck, "-:.75 %s:.75 %s:.5 -:.5 %s:.5 -:.5 %s:.5" % (hi, hi, hi, hi), .055, b * 4)
    t.hits(kick, "k", "x..x.x..", .5, .4); t.hits(block(1050), "w", "..x.x.xo", .25, .11); t.hits(snare, "s", "......xo", .5, .12); t.hits(tick, "t", "xo", .5, .06)
    t.done("teatro")


# --- El Proyeccionista: Lumen, ragtime de pianola a toda luz -------------------

def piano(f, d=.3): return mix((tone(.5, f, f * .999, 6.5, (1, .5, .35, .18, .12, .06), .002), 1, 0), (tone(.45, f * 1.006, f * 1.006, 7, (1, .4, .2), .002), .5, 0), (noise(.015, 4000, 2500, 160, .5), .25, 0))


def lumen():
    t = Tune(184, 64)
    A = "A5:.5 D6:.5 -:.5 A5:.5 F5:.5 A5:1 D5:.5 | E5:.5 F5:.5 G5:.5 A5:1 F5:1 -:.5 | A#5:.5 D6:.5 -:.5 A#5:.5 G5:.5 A#5:1 D5:.5 | C#5:.5 E5:.5 G5:.5 A#5:1 A5:1.5"
    A2 = "A5:.5 D6:.5 -:.5 A5:.5 F5:.5 A5:1 D5:.5 | F6:.5 E6:.5 D6:.5 A5:1 F5:1 -:.5 | G5:.5 A5:.5 A#5:.5 E6:.5 C#6:.5 A5:1 E5:.5 | D6:.5 A5:.5 F5:.5 D5:.5 D6:2"
    B = "F6:1.5 E6:.5 C6:1 A5:1 | A#5:.5 C6:.5 D6:1 F5:2 | E6:1.5 D6:.5 A#5:1 G5:1 | A5:.5 A#5:.5 C6:1 A5:2"
    B2 = "D6:.5 C6:.5 A#5:.5 A5:.5 G5:1 D6:1 | C6:.5 A#5:.5 A5:.5 G5:.5 F5:1 C6:1 | A#5:.5 A5:.5 G5:.5 F5:.5 E5:.5 G5:.5 C#6:1 | E6:.5 C#6:.5 A5:.5 G5:.5 E5:.5 C#5:.5 A4:1"
    check("lumen", 16, A, A2, B, B2)
    for i, p in enumerate((A, A2, B, B2)):
        t.play(piano, p, .20, i * 16, .8); t.play(piano, p, .09, i * 16, .8, -1)
    t.play(brass, "D5:4 | A4:4 | G4:4 | A4:4 | D5:4 | F5:4 | E5:4 | D5:4", .07); t.play(theremin, B, .08, 32, .9); t.play(brass, B2, .10, 48, .8)
    ch = {"Dm": ("D2", "A2", "F3+A3+D4"), "Gm": ("G2", "D2", "G3+A#3+D4"), "A7": ("A2", "E2", "G3+C#4+E4"), "F": ("F2", "C3", "F3+A3+C4"), "Bb": ("A#2", "F2", "F3+A#3+D4"), "C": ("C2", "G2", "G3+C4+E4")}
    for b, c in enumerate("Dm Dm Gm A7 Dm Dm A7 Dm F Bb C F Gm F A7 A7".split()):
        lo, fi, hi = ch[c]
        t.play(piano, "%s:1 %s:1 %s:1 %s:1" % (lo, hi, fi, hi), .11, b * 4, .6); t.play(upright, "%s:1 -:1 %s:1 -:1" % (lo, fi), .42, b * 4)
    t.hits(kick, "k", "x", 1, .42); t.hits(snare, "s", ".x", 1, .17); t.hits(ride, "r", "xo", .5, .11); t.hits(block(1300), "w", "..x..x.o", .5, .09)
    for b in (0, 32): t.put(b, "cr", crash, .14)
    t.done("lumen")


# --- Umbra: la misma melodía, quemada: órgano, metales graves y tambores -------

def umbra():
    t = Tune(168, 64)
    A = "D5:2 A4:1 F4:1 | G4:1 F4:1 E4:2 | A#4:2 G4:1 D4:1 | C#4:1 E4:1 A4:2"
    A2 = "D5:2 A4:1 F5:1 | E5:1 D5:1 D#5:2 | D5:1 C#5:1 A#4:1 E4:1 | D4:4"
    B = "D5:.5 D5:.5 D#5:.5 D5:.5 A4:2 | D5:.5 D5:.5 F5:.5 D#5:.5 D5:2 | G5:.5 G5:.5 G#5:.5 G5:.5 D5:2 | F5:.5 E5:.5 D#5:.5 C#5:.5 A4:2"
    B2 = "A5:3 G#5:1 | F5:2 D5:2 | D#5:3 D5:1 | C#5:2 E5:2"
    check("umbra", 16, A, A2, B, B2)
    for i, p in enumerate((A, A2, B, B2)):
        t.play(organ, p, .11, i * 16, .9); t.play(brass, p, .15, i * 16, .85, -1)
    t.play(buzz, B, .05, 32, .7)
    t.play(organ, "D3+A3+D4:4 | D3+G3+A#3:4 | G3+A#3+D4:4 | A3+C#4+E4:4 | D3+A3+D4:4 | D#3+G3+A#3:4 | A3+C#4+G4:4 | D3+A3+D4:4 | D3+A3+D4:8 | G3+A#3+D4:4 | A3+C#4+E4:4 | F3+A3+D4:4 | D3+F3+A3:4 | D#3+G3+A#3:4 | A3+C#4+G4:4", .05, 0, .95)
    bass = "D2:.5 D2:.5 D2:.5 D2:.5 D2:.5 D2:.5 F2:.5 D2:.5 | D2:.5 D2:.5 D2:.5 D2:.5 G2:.5 F2:.5 E2:.5 C#2:.5 | G2:.5 G2:.5 G2:.5 G2:.5 G2:.5 G2:.5 A#2:.5 G2:.5 | A2:.5 A2:.5 A2:.5 A2:.5 A2:.5 G2:.5 E2:.5 C#2:.5"
    t.loop(sub, bass, .30, .6)
    t.hits(taiko, "T", "x..x..x.x..x.xx.", .5, .5); t.hits(snare, "s", "..x...x...x...xo", .5, .19); t.hits(tick, "t", "xo", .5, .08); t.hits(tom(120), "a", "......xx", .5, .22)
    for b in (0, 16, 32, 48): t.put(b, "cr", crash, .15)
    for b in (0, 32): t.put(b, "bell", chime(147), .3)
    t.done("umbra")


# --- Final: vals de caja de música para los finales ----------------------------

def final():
    t = Tune(104, 48)
    A = "F5:2 A5:1 | C6:2 A5:1 | A#5:2 G5:1 | A5:3 | G5:2 A#5:1 | D6:2 C6:1 | A5:1 G5:1 E5:1 | F5:3"
    B = "A5:1 A#5:1 C6:1 | D6:2 C6:1 | A#5:1 A5:1 G5:1 | C6:3 | D6:1 C6:1 A#5:1 | A5:2 F5:1 | G5:1 A5:1 E5:1 | F5:3"
    check("final", 24, A, B)
    t.play(box, A, .22); t.play(flute, B, .17, 24, .95); t.play(box, B, .11, 24)
    ch = {"F": ("F2", "A3+C4+F4"), "Bb": ("A#2", "A#3+D4+F4"), "Gm": ("G2", "A#3+D4+G4"), "C7": ("C2", "A#3+C4+E4"), "Dm": ("D2", "A3+D4+F4")}
    for b, c in enumerate("F F Gm F Gm Bb C7 F F Bb Gm F Bb F C7 F".split()):
        lo, hi = ch[c]
        t.play(upright, lo + ":1", .42, b * 3); t.play(piano, "%s:1 %s:1" % (hi, hi), .055, b * 3 + 1, .7)
    t.done("final")


# --- Casino: cha-cha-chá de vibráfono y trompetas con sordina -------------------

def vibes(f, d=.4): return mix((tone(.9, f, f, 3.6, (1, .02, .12, .25), .002, .006), 1, 0), (tone(.12, f * 4, f * 4, 30), .2, 0))
def muted(f, d): return tone(d + .06, f * .99, f, 2.0 / (d + .1), (.5, 1, .9, .3, .5, .25, .2), .015, .006)
def shaker(): return noise(.06, 6500, 5200, 48, .5)
def conga(f): return lambda: mix((tone(.2, f * 1.15, f, 15, (1, .35, .1)), 1, 0), (noise(.02, 2500, 1200, 110, .5), .3, 0))


def casino():
    t = Tune(140, 64)
    A = "G5:.5 A#5:.5 C6:1 -:.5 A#5:.5 G5:1 | F5:.5 G5:.5 D#5:1 C5:2 | G#5:.5 C6:.5 D#6:1 -:.5 D6:.5 C6:1 | B5:.5 D6:.5 G5:1 G5:2"
    A2 = "G5:.5 A#5:.5 C6:1 -:.5 D#6:.5 D6:1 | C6:.5 A#5:.5 G5:1 D#5:2 | F5:.5 G5:.5 G#5:.5 F5:.5 D5:1 B4:1 | C5:1 -:.5 G5:.5 C6:1 -:1"
    B = "D#6:1.5 D6:.5 C6:1 A#5:1 | G#5:1 C6:1 D#5:2 | D6:1.5 C6:.5 A#5:1 G#5:1 | G5:3 -:1"
    B2 = "C6:.5 C6:.5 -:.5 C6:.5 A#5:1 G5:1 | G#5:.5 G#5:.5 -:.5 G#5:.5 G5:1 F5:1 | D#5:.5 F5:.5 G5:.5 G#5:.5 B5:1 D6:1 | C6:.5 G5:.5 D#5:.5 G5:.5 C5:2"
    check("casino", 16, A, A2, B, B2)
    t.play(vibes, A, .21); t.play(vibes, A2, .21, 16); t.play(muted, B, .15, 32, .85); t.play(vibes, B, .08, 32); t.play(muted, B2, .15, 48, .7); t.play(vibes, B2, .10, 48)
    ch = {"Cm": ("C2", "G2", "D#4+G4+A#4"), "Fm": ("F2", "C2", "D#4+G#4+C5"), "Ab": ("G#2", "D#2", "D#4+G4+C5"), "G7": ("G2", "D2", "F4+G4+B4"), "Bb": ("A#2", "F2", "D4+F4+G#4"), "Eb": ("D#2", "A#2", "D4+G4+A#4")}
    for b, c in enumerate("Cm Cm Ab G7 Cm Eb G7 Cm Eb Ab Bb Eb Cm Fm G7 Cm".split()):
        lo, fi, hi = ch[c]
        # Tumbao: el bajo se adelanta y el piano contesta
        t.play(upright, "%s:1.5 %s:1 %s:.5 %s:1" % (lo, fi, lo, fi), .5, b * 4); t.play(stab, "-:.5 %s:.5 -:.5 %s:1 %s:.5 -:.5 %s:.5" % (hi, hi, hi, hi), .055, b * 4)
    t.hits(kick, "k", "x..x..x.", .5, .32); t.hits(shaker, "sh", "xoxo", .25, .13); t.hits(conga(196), "c1", "......xx", .5, .3); t.hits(conga(294), "c2", "x.x..x..", .5, .16)
    t.hits(block(1700), "cl", "..x.x...x..x..x.", .5, .13); t.hits(chime(1568), "tr", "x.......", 4, .05)
    for b in (0, 32): t.put(b, "cr", crash, .1)
    t.done("casino")


def whistle(f, d): return mix((tone(d + .08, f * .985, f, .8 / (d + .2), (1, .06, .03), .03, .012), 1, 0), (noise(d + .05, f, f, 2, .12, .03), .10, 0))
def telegraph(): return tone(.045, 1250, 1230, 40, (1, .2, .5), .001)


def correos():
    # Galop de reparto: silba la cartera, contesta la corneta y el telégrafo no calla
    t = Tune(152, 64)
    A = "D5:.5 G5:.5 B5:1 A5:.5 G5:.5 E5:1 | D5:.5 G5:.5 A5:.5 B5:.5 A5:2 | D5:.5 G5:.5 B5:1 C6:.5 B5:.5 A5:1 | G5:.5 E5:.5 F#5:.5 A5:.5 G5:2"
    A2 = "B5:.5 B5:.5 D6:1 C6:.5 A5:.5 F#5:1 | A5:.5 A5:.5 C6:1 B5:.5 G5:.5 D5:1 | E5:.5 G5:.5 C6:1 B5:.5 A5:.5 G5:1 | A5:.5 F#5:.5 D5:.5 F#5:.5 G5:1 -:1"
    B = "G4:.5 C5:.5 E5:.5 G5:1.5 E5:1 | G4:.5 B4:.5 D5:.5 G5:1.5 D5:1 | A4:.5 D5:.5 F#5:.5 A5:1.5 F#5:1 | G5:1 D5:.5 D5:.5 G5:2"
    B2 = "E5:.5 G5:.5 C6:1 E6:1 C6:1 | D5:.5 G5:.5 B5:1 D6:1 B5:1 | C6:.5 B5:.5 A5:.5 G5:.5 F#5:1 A5:1 | G5:.5 B5:.5 D6:.5 B5:.5 G5:2"
    check("correos", 16, A, A2, B, B2)
    t.play(whistle, A, .20); t.play(whistle, A2, .20, 16); t.play(brass, B, .15, 32, .8); t.play(whistle, B2, .19, 48); t.play(brass, B2, .07, 48, .7)
    ch = {"G": ("G2", "D2", "G4+B4+D5"), "C": ("C3", "G2", "E4+G4+C5"), "D7": ("D3", "A2", "F#4+A4+C5"), "Em": ("E2", "B2", "G4+B4+E5"), "Am": ("A2", "E2", "E4+A4+C5")}
    for b, c in enumerate("G D7 G G D7 G C D7 C G D7 G C G D7 G".split()):
        lo, fi, hi = ch[c]
        t.play(tuba, "%s:1 %s:1 %s:1 %s:1" % (lo, fi, lo, fi), .42, b * 4); t.play(stab, "-:.5 %s:.5 -:.5 %s:.5 -:.5 %s:.5 -:.5 %s:.5" % (hi, hi, hi, hi), .06, b * 4)
    t.hits(kick, "k", "x.x.", 1, .3); t.hits(snare, "s", ".x.x.x.x", .5, .12); t.hits(snare, "s2", "......xx", .25, .06)
    # S.O.S. en Morse, por si alguien lo pilla
    t.hits(telegraph, "tg", "x.x.x...xx.xx.xx....x.x.x.......", .25, .09)
    for b in (0, 32): t.put(b, "cr", crash, .1)
    t.done("correos")


ALL = [correos, casino, lumen, umbra, final, castillo, catedral, muelle, ciudad, ladera, cementerio, circo, dojo, teatro]
if __name__ == "__main__":
    random.seed(11)
    want = sys.argv[1:]
    for f in ALL:
        if not want or f.__name__ in want: f()
