# Cow (Attract an Animal, Meadow, common). Built from docs/Animal Blueprint.md (D-040).
# Base: the project's Fox (assets/source/animals/woodland/fox.py), itself adapted from the
# lihfolk-stud-voxel arctic_fox.py example; quadruped box rig re-proportioned to a long low cow.
# Hero features: big box head with a wide pink muzzle, sideways ears, tiny stepped horns,
# 5 asymmetric black patch clusters, split hooves, tufted hanging tail, red collar + gold bell.
import math
S, TAU = math.sin, math.tau
EASE = lambda u: u * u * (3 - 2 * u)

NAME = 'Cow'
STUDS = 5.0
# W1 main, W2 highlight (tops), W3 side shade, W4 belly; MZ/MD muzzle; BK patches; HF hooves
PALETTE = dict(W1='f4f1ea', W2='ffffff', W3='d9d3c7', W4='f1e2dd', MZ='ffa9b9', MD='f08da0',
               BK='23252e', HF='4a3a30', HN='f3e3b3', CL='e8423a', GD='ffc93d',
               EY='1d2030', IR='4a3326', WH='ffffff', NS='7a2c3c', PK='ff9fb6')
GLOW = set()
BONES = [('root', (0, 0, 0), (0, 0, 0.3), None),
         ('body', (0, 0.05, 0.5), (0, 0.05, 0.8), 'root'),
         ('head', (0, -0.52, 0.74), (0, -0.52, 1.1), 'body'),
         ('jaw', (0, -0.86, 0.74), (0, -1.00, 0.72), 'head'),
         ('tail1', (0, 0.61, 0.80), (0, 0.61, 0.56), 'body'),
         ('tail2', (0, 0.61, 0.56), (0, 0.61, 0.36), 'tail1'),
         ('tail3', (0, 0.61, 0.36), (0, 0.61, 0.16), 'tail2')]
for s, sx in (('L', 1), ('R', -1)):
    BONES += [(f'ear.{s}', (0.30 * sx, -0.59, 1.05), (0.46 * sx, -0.59, 1.05), 'head'),
              (f'leg.{s}', (0.21 * sx, -0.31, 0.36), (0.21 * sx, -0.31, 0.0), 'body'),
              (f'hind.{s}', (0.21 * sx, 0.41, 0.36), (0.21 * sx, 0.41, 0.0), 'body')]
HEAD = dict(scale=1.35, pivot=(0, -0.52, 0.74), bones=('head', 'jaw', 'ear.L', 'ear.R'))


def build(K):
    span, sym = K.span, K.sym
    # ---- torso: long stepped loaf, pale belly, highlight back
    span(-0.42, 0.50, -0.26, 0.26, 0.26, 0.32, 'W4', 'body')        # belly
    span(-0.50, 0.58, -0.34, 0.34, 0.32, 0.78, 'W1', 'body')        # core
    sym(-0.42, 0.50, 0.34, 0.38, 0.38, 0.72, 'W3', 'body')          # side step
    span(-0.44, 0.52, -0.28, 0.28, 0.78, 0.84, 'W2', 'body')        # back
    span(-0.30, 0.40, -0.18, 0.18, 0.84, 0.87, 'W2', 'body')        # back cap (spine ridge)
    # udder: small pink block, 2 teats
    span(0.20, 0.40, -0.12, 0.12, 0.20, 0.26, 'MZ', 'body')
    for sx in (1, -1):
        span(0.26, 0.30, 0.04 * sx, 0.08 * sx, 0.15, 0.20, 'MD', 'body')
    # ---- patches: 5 irregular square clusters, proud 0.01 of the surface, asymmetric
    # left side (x = +0.38 face of the side step)
    span(-0.32, -0.12, 0.38, 0.39, 0.50, 0.66, 'BK', 'body')
    span(-0.24, -0.06, 0.38, 0.39, 0.42, 0.50, 'BK', 'body')
    span(-0.40, -0.32, 0.38, 0.39, 0.56, 0.70, 'BK', 'body')
    span(0.18, 0.40, 0.38, 0.39, 0.44, 0.60, 'BK', 'body')
    span(0.24, 0.34, 0.38, 0.39, 0.60, 0.70, 'BK', 'body')
    # right side (x = -0.38 face)
    span(-0.10, 0.16, -0.39, -0.38, 0.46, 0.66, 'BK', 'body')
    span(-0.04, 0.08, -0.39, -0.38, 0.66, 0.72, 'BK', 'body')
    span(0.32, 0.48, -0.39, -0.38, 0.54, 0.70, 'BK', 'body')
    span(0.36, 0.44, -0.39, -0.38, 0.44, 0.54, 'BK', 'body')
    # saddle over the back, spilling onto the right flank top
    span(-0.06, 0.20, -0.30, 0.06, 0.84, 0.885, 'BK', 'body')
    span(0.00, 0.14, -0.35, -0.28, 0.72, 0.84, 'BK', 'body')
    # ---- legs: short square, dark split hooves, one black sock
    for sx, s in K.sides():
        for b, y0, y1 in ((f'leg.{s}', -0.40, -0.22), (f'hind.{s}', 0.32, 0.50)):
            span(y0, y1, 0.12 * sx, 0.30 * sx, 0.08, 0.36, 'W1', b)
            span(y0 - 0.01, y1 + 0.01, 0.11 * sx, 0.31 * sx, 0.0, 0.08, 'HF', b)
            span(y0 - 0.02, y0 - 0.01, 0.20 * sx, 0.22 * sx, 0.0, 0.07, 'BK', b)   # hoof split
    span(-0.38, -0.24, 0.30, 0.31, 0.12, 0.30, 'BK', 'leg.L')        # sock patch (outer face)
    span(-0.41, -0.40, 0.14, 0.28, 0.20, 0.30, 'BK', 'leg.L')        # wraps the front face
    # ---- head (scaled 1.35 around the neck)
    span(-0.58, -0.44, -0.22, 0.22, 0.66, 0.86, 'W1', 'head')       # neck
    span(-0.86, -0.46, -0.30, 0.30, 0.74, 1.12, 'W1', 'head')       # skull
    span(-0.80, -0.52, -0.24, 0.24, 1.12, 1.16, 'W2', 'head')       # crown
    sym(-0.80, -0.52, 0.30, 0.32, 0.78, 1.06, 'W3', 'head')          # cheek shade
    # head patch: black over the right side and crown corner
    span(-0.68, -0.52, -0.31, -0.30, 0.96, 1.10, 'BK', 'head')      # around the ear base
    span(-0.60, -0.52, -0.31, -0.30, 0.88, 0.96, 'BK', 'head')      # irregular step down
    span(-0.68, -0.54, -0.24, -0.10, 1.16, 1.17, 'BK', 'head')      # spills over the crown
    # muzzle: wide pink block with a darker lip, square nostrils
    span(-1.00, -0.86, -0.26, 0.26, 0.76, 0.92, 'MZ', 'head')
    span(-0.98, -0.86, -0.22, 0.22, 0.92, 0.95, 'MZ', 'head')       # muzzle top step
    sym(-0.98, -0.88, 0.26, 0.27, 0.78, 0.90, 'MD', 'head')          # muzzle side shade
    for sx in (1, -1):
        span(-1.01, -1.00, 0.08 * sx, 0.16 * sx, 0.83, 0.89, 'NS', 'head')   # nostrils
    span(-1.005, -1.00, -0.10, 0.10, 0.775, 0.785, 'NS', 'head')    # mouth line
    span(-0.98, -0.86, -0.22, 0.22, 0.71, 0.76, 'MD', 'jaw')        # lower lip / chin
    span(-0.96, -0.88, -0.10, 0.10, 0.755, 0.76, 'PK', 'jaw')       # mouth (shows when open)
    for sx in (1, -1):   # eyes: dark block, brown iris, 2 white shines, blush, all proud of the face
        span(-0.88, -0.86, 0.09 * sx, 0.22 * sx, 0.96, 1.09, 'EY', 'head')
        span(-0.885, -0.88, 0.11 * sx, 0.19 * sx, 0.97, 1.03, 'IR', 'head')
        span(-0.89, -0.885, 0.15 * sx, 0.20 * sx, 1.04, 1.08, 'WH', 'head')
        span(-0.89, -0.885, 0.105 * sx, 0.125 * sx, 0.975, 0.995, 'WH', 'head')
        span(-0.875, -0.86, 0.22 * sx, 0.29 * sx, 0.96, 1.00, 'PK', 'head')   # blush
    # ears: flat and sideways, pink inside on the front face; the right ear is black
    for sx, s in K.sides():
        b = f'ear.{s}'
        main = 'BK' if s == 'R' else 'W1'
        span(-0.64, -0.54, 0.30 * sx, 0.44 * sx, 0.99, 1.11, main, b)
        span(-0.63, -0.55, 0.44 * sx, 0.48 * sx, 1.01, 1.09, main, b)          # stepped tip
        span(-0.645, -0.64, 0.32 * sx, 0.43 * sx, 1.01, 1.09, 'PK', b)
    # horns: two tiny stepped cream nubs angled outward (kept short so they read as a cow, not a bull)
    for sx in (1, -1):
        span(-0.66, -0.58, 0.14 * sx, 0.22 * sx, 1.16, 1.23, 'HN', 'head')
        span(-0.65, -0.59, 0.20 * sx, 0.27 * sx, 1.23, 1.28, 'HN', 'head')
    # tuft between the horns
    span(-0.76, -0.62, -0.08, 0.08, 1.16, 1.20, 'W2', 'head')
    # collar + gold cowbell under the chin
    span(-0.60, -0.42, -0.24, 0.24, 0.68, 0.74, 'CL', 'head')
    span(-0.66, -0.60, -0.06, 0.06, 0.58, 0.70, 'GD', 'head')
    span(-0.665, -0.66, -0.02, 0.02, 0.59, 0.63, 'BK', 'head')     # clapper
    span(-0.65, -0.61, -0.04, 0.04, 0.70, 0.72, 'GD', 'head')       # bell loop
    # ---- tail: thin, hanging, stepped black tuft
    span(0.58, 0.64, -0.04, 0.04, 0.56, 0.80, 'W1', 'tail1')
    span(0.585, 0.635, -0.035, 0.035, 0.36, 0.56, 'W3', 'tail2')
    span(0.56, 0.66, -0.07, 0.07, 0.20, 0.36, 'BK', 'tail3')
    span(0.57, 0.65, -0.05, 0.05, 0.15, 0.20, 'BK', 'tail3')


def idle(f):   # slow weight shift side to side + chewing
    ph = TAU * f / 120
    chew = S(TAU * f / 20)
    return {'body': (0, 2.5 * S(ph), 0), 'head': (-2 * S(ph + 0.6), 0, 6 * S(ph * 0.5)),
            'jaw': (3 * abs(chew), 0, 7 * chew),
            'ear.L': (0, 0, 6 * S(ph * 2)), 'ear.R': (0, 0, -6 * S(ph * 2 + 1)),
            'tail1': (0, 0, 8 * S(ph * 2)), 'tail2': (0, 0, 10 * S(ph * 2 - 0.6)), 'tail3': (0, 0, 12 * S(ph * 2 - 1.2))}


def walk(f):   # plodding walk: diagonal pairs, heavy body roll, head nods
    ph = TAU * f / 28; c = math.cos(ph)
    a = 20 * S(ph)
    return {'leg.L': (-a, 0, 0), 'hind.R': (-a, 0, 0), 'leg.R': (a, 0, 0), 'hind.L': (a, 0, 0),
            'body': (0, 3 * c, 1.5 * S(ph)), 'head': (-4 * abs(S(ph)), -2 * c, -2 * S(ph)),
            'ear.L': (0, 0, 8 * abs(c)), 'ear.R': (0, 0, -8 * abs(c)),
            'tail1': (0, 0, 10 * S(ph - 0.8)), 'tail2': (0, 0, 12 * S(ph - 1.4)), 'tail3': (0, 0, 14 * S(ph - 2.0)),
            'root_loc': (0, 0, 0.025 * abs(S(ph)))}


def graze(f):  # head down to the grass, chew three times, head back up
    t = EASE(min(f / 12, 1)) if f < 48 else EASE(max(0, 1 - (f - 48) / 12))
    chew = S(TAU * f / 12) if 12 <= f < 48 else 0
    return {'head': (28 * t, 0, 3 * chew), 'jaw': (5 * abs(chew), 0, 6 * chew), 'body': (3 * t, 0, 0),
            'leg.L': (-4 * t, 0, 0), 'leg.R': (-4 * t, 0, 0),
            'ear.L': (0, 0, -10 * t), 'ear.R': (0, 0, 10 * t),
            'tail1': (0, 0, 8 * S(TAU * f / 30)), 'tail2': (0, 0, 10 * S(TAU * f / 30 - 0.6))}


def moo(f):    # head lifts, mouth opens wide, ears flick back, tail swishes
    t = EASE(min(f / 8, 1)) if f < 30 else EASE(max(0, 1 - (f - 30) / 10))
    ph = TAU * f / 12
    return {'head': (-18 * t, 0, 0), 'jaw': (22 * t, 0, 0), 'body': (-3 * t, 0, 0),
            'ear.L': (0, -10 * t, 12 * t), 'ear.R': (0, 10 * t, -12 * t),
            'tail1': (0, 0, 18 * S(ph) * t), 'tail2': (0, 0, 22 * S(ph - 0.8) * t), 'tail3': (0, 0, 26 * S(ph - 1.6) * t)}


CLIPS = {'Idle': (120, idle), 'Walk': (28, walk), 'Graze': (60, graze), 'Moo': (40, moo)}
PREVIEW = dict(target=(0, -0.15, 0.80), ortho=3.6, shots=[('Graze', 30), ('Moo', 20)], loop='Walk')
