# Pig (Attract an Animal, Meadow, common, carrot bait). Built from docs/Animal Blueprint.md (D-040),
# live in Blender via tools/live_stud.py. Base: the project's Cow (quadruped box rig), re-proportioned
# to a short round barrel. Hero features: big flat square snout, floppy forward ears, corkscrew tail,
# split hooves, a mud splash on the right flank and hind leg.
import math
S, TAU = math.sin, math.tau
EASE = lambda u: u * u * (3 - 2 * u)

NAME = 'Pig'
STUDS = 5.0
# P1 main, P2 highlight (tops), P3 side shade, P4 belly; SN/SD snout + rim; MD mud; HF hooves
PALETTE = dict(P1='ffb8c8', P2='ffc6d3', P3='f797b0', P4='ffe6ec', SN='ffd0dc', SD='ef8aa6',
               MD='8a5a3c', HF='6b3a44', NS='b0405f',
               EY='1d2030', IR='4a3326', WH='ffffff', PK='ff6f96')
GLOW = set()
BONES = [('root', (0, 0, 0), (0, 0, 0.3), None),
         ('body', (0, 0.03, 0.45), (0, 0.03, 0.75), 'root'),
         ('head', (0, -0.46, 0.62), (0, -0.46, 0.95), 'body'),
         ('jaw', (0, -0.66, 0.52), (0, -0.84, 0.50), 'head'),
         ('tail1', (0, 0.54, 0.56), (0, 0.62, 0.62), 'body'),
         ('tail2', (0, 0.62, 0.62), (0, 0.62, 0.74), 'tail1')]
for s, sx in (('L', 1), ('R', -1)):
    BONES += [(f'ear.{s}', (0.22 * sx, -0.57, 0.96), (0.22 * sx, -0.76, 0.96), 'head'),
              (f'leg.{s}', (0.20 * sx, -0.26, 0.28), (0.20 * sx, -0.26, 0.0), 'body'),
              (f'hind.{s}', (0.20 * sx, 0.36, 0.28), (0.20 * sx, 0.36, 0.0), 'body')]
HEAD = dict(scale=1.35, pivot=(0, -0.46, 0.62), bones=('head', 'jaw', 'ear.L', 'ear.R'))


def build(K):
    span, sym = K.span, K.sym
    # ---- torso: short stepped barrel, lighter belly, highlight back
    span(-0.36, 0.42, -0.26, 0.26, 0.20, 0.28, 'P4', 'body')        # belly
    span(-0.44, 0.50, -0.34, 0.34, 0.28, 0.70, 'P1', 'body')        # core
    sym(-0.38, 0.44, 0.34, 0.39, 0.34, 0.64, 'P3', 'body')          # side step (widest)
    span(-0.38, 0.44, -0.28, 0.28, 0.70, 0.77, 'P2', 'body')        # back
    span(-0.26, 0.32, -0.18, 0.18, 0.77, 0.80, 'P2', 'body')        # back cap
    span(-0.48, -0.44, -0.26, 0.26, 0.34, 0.64, 'P1', 'body')       # chest step
    span(0.50, 0.54, -0.26, 0.26, 0.34, 0.64, 'P1', 'body')         # rump step
    # mud splash on the right flank (x = -0.39 face of the side step, the hero-shot side), proud 0.01
    span(0.18, 0.40, -0.40, -0.39, 0.34, 0.44, 'MD', 'body')
    span(0.26, 0.36, -0.40, -0.39, 0.44, 0.50, 'MD', 'body')
    span(0.10, 0.18, -0.40, -0.39, 0.34, 0.39, 'MD', 'body')
    # ---- legs: very short, split hooves
    for sx, s in K.sides():
        for b, y0, y1 in ((f'leg.{s}', -0.34, -0.18), (f'hind.{s}', 0.28, 0.44)):
            span(y0, y1, 0.12 * sx, 0.28 * sx, 0.06, 0.30, 'P1', b)
            span(y0 - 0.01, y1 + 0.01, 0.11 * sx, 0.29 * sx, 0.0, 0.06, 'HF', b)
            span(y0 - 0.02, y0 - 0.01, 0.19 * sx, 0.21 * sx, 0.0, 0.05, 'NS', b)   # hoof split
    span(0.30, 0.42, -0.29, -0.28, 0.06, 0.20, 'MD', 'hind.R')       # mud on the hind leg
    # ---- head (scaled 1.35 around the neck)
    span(-0.54, -0.42, -0.24, 0.24, 0.50, 0.80, 'P1', 'head')       # neck
    span(-0.80, -0.42, -0.30, 0.30, 0.52, 0.94, 'P1', 'head')       # skull
    span(-0.74, -0.48, -0.24, 0.24, 0.94, 0.98, 'P2', 'head')       # crown
    sym(-0.74, -0.48, 0.30, 0.32, 0.56, 0.86, 'P3', 'head')          # cheek shade
    # snout: big flat square disc with a darker rim and two square nostrils
    span(-0.91, -0.80, -0.17, 0.17, 0.56, 0.76, 'SN', 'head')
    sym(-0.90, -0.81, 0.17, 0.18, 0.58, 0.74, 'SD', 'head')          # rim sides
    span(-0.90, -0.81, -0.15, 0.15, 0.76, 0.77, 'SD', 'head')       # rim top
    for sx in (1, -1):
        span(-0.92, -0.91, 0.04 * sx, 0.10 * sx, 0.61, 0.70, 'NS', 'head')   # nostrils
    # smile under the snout, corners turned up
    span(-0.805, -0.80, -0.08, 0.08, 0.535, 0.545, 'NS', 'head')
    for sx in (1, -1):
        span(-0.805, -0.80, 0.08 * sx, 0.11 * sx, 0.545, 0.56, 'NS', 'head')
    span(-0.84, -0.62, -0.18, 0.18, 0.48, 0.52, 'P3', 'jaw')        # chin
    span(-0.82, -0.66, -0.10, 0.10, 0.52, 0.525, 'PK', 'jaw')       # mouth (shows when open)
    for sx in (1, -1):   # eyes: dark block, brown iris, 2 white shines, blush, all proud of the face
        span(-0.82, -0.80, 0.08 * sx, 0.20 * sx, 0.78, 0.90, 'EY', 'head')
        span(-0.825, -0.82, 0.10 * sx, 0.17 * sx, 0.79, 0.85, 'IR', 'head')
        span(-0.83, -0.825, 0.14 * sx, 0.19 * sx, 0.86, 0.89, 'WH', 'head')
        span(-0.83, -0.825, 0.095 * sx, 0.115 * sx, 0.795, 0.815, 'WH', 'head')
        span(-0.815, -0.80, 0.21 * sx, 0.28 * sx, 0.72, 0.77, 'PK', 'head')   # blush
    # ears: stepped flaps at the top corners, flopping forward and down over the brow
    for sx, s in K.sides():
        b = f'ear.{s}'
        span(-0.62, -0.50, 0.10 * sx, 0.34 * sx, 0.94, 1.08, 'P1', b)       # root, standing
        span(-0.72, -0.62, 0.13 * sx, 0.35 * sx, 0.96, 1.08, 'P1', b)       # leaning forward
        span(-0.80, -0.72, 0.17 * sx, 0.35 * sx, 0.90, 1.02, 'P3', b)       # flap dipping down
        span(-0.86, -0.80, 0.21 * sx, 0.35 * sx, 0.86, 0.96, 'SD', b)       # tip, flopped past the brow
        span(-0.625, -0.62, 0.15 * sx, 0.30 * sx, 1.08, 1.085, 'P2', b)     # top highlight edge
    # ---- tail: 4-block corkscrew
    span(0.54, 0.61, -0.04, 0.04, 0.51, 0.60, 'P1', 'tail1')
    span(0.58, 0.65, 0.00, 0.08, 0.58, 0.65, 'P3', 'tail1')
    span(0.60, 0.67, -0.05, 0.04, 0.64, 0.71, 'P1', 'tail2')
    span(0.55, 0.62, -0.08, -0.01, 0.68, 0.76, 'P3', 'tail2')


def idle(f):   # sniffing bursts, ears flop, tail wiggles
    ph = TAU * f / 90
    sniff = S(TAU * f / 8) * max(0, S(TAU * f / 45))
    return {'body': (0, 1.5 * S(ph), 0), 'head': (-3 - 3 * sniff, 0, 4 * S(ph * 0.5)),
            'jaw': (2 * abs(sniff), 0, 0),
            'ear.L': (6 * S(ph * 2), 0, 0), 'ear.R': (6 * S(ph * 2 + 1.2), 0, 0),
            'tail1': (0, 0, 20 * S(TAU * f / 15)), 'tail2': (0, 0, 25 * S(TAU * f / 15 - 0.7))}


def walk(f):   # bouncy trot: diagonal pairs, body bob, ears bounce
    ph = TAU * f / 20; c = math.cos(ph)
    a = 26 * S(ph)
    return {'leg.L': (-a, 0, 0), 'hind.R': (-a, 0, 0), 'leg.R': (a, 0, 0), 'hind.L': (a, 0, 0),
            'body': (0, 3 * c, 2 * S(ph)), 'head': (-3 * abs(S(ph)), -2 * c, -2 * S(ph)),
            'ear.L': (10 * abs(c), 0, 0), 'ear.R': (10 * abs(c), 0, 0),
            'tail1': (0, 0, 18 * S(ph * 2)), 'tail2': (0, 0, 22 * S(ph * 2 - 0.8)),
            'root_loc': (0, 0, 0.04 * abs(S(ph)))}


def root_(f):  # head down, nose rooting side to side in the dirt, head back up
    t = EASE(min(f / 10, 1)) if f < 40 else EASE(max(0, 1 - (f - 40) / 10))
    w = S(TAU * f / 8) if 10 <= f < 40 else 0
    return {'head': (30 * t, 0, 10 * w), 'jaw': (6 * abs(w), 0, 0), 'body': (4 * t, 0, 0),
            'leg.L': (-5 * t, 0, 0), 'leg.R': (-5 * t, 0, 0),
            'ear.L': (14 * t, 0, 0), 'ear.R': (14 * t, 0, 0),
            'tail1': (0, 0, 22 * S(TAU * f / 12)), 'tail2': (0, 0, 26 * S(TAU * f / 12 - 0.7))}


def happy(f):  # two bounces, tail spins, ears flap, mouth opens
    ph = TAU * f / 15
    up = abs(S(ph))
    return {'body': (-6 * up, 0, 0), 'head': (-10 * up, 0, 0), 'jaw': (14 * up, 0, 0),
            'leg.L': (-18 * up, 0, 0), 'leg.R': (-18 * up, 0, 0), 'hind.L': (14 * up, 0, 0), 'hind.R': (14 * up, 0, 0),
            'ear.L': (-16 * up, 0, 0), 'ear.R': (-16 * up, 0, 0),
            'tail1': (0, 0, 45 * S(ph * 2)), 'tail2': (0, 0, 50 * S(ph * 2 - 0.8)),
            'root_loc': (0, 0, 0.14 * up)}


CLIPS = {'Idle': (90, idle), 'Walk': (20, walk), 'Root': (50, root_), 'Happy': (30, happy)}
PREVIEW = dict(target=(0, -0.15, 0.62), ortho=3.0, shots=[('Root', 25), ('Happy', 4)], loop='Walk')
