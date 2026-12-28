"""Сонгодог зохиолуудын хавтасны зураг (400x600). `python3 tool/covers/covers.py ГАРАХ_ХАВТАС`

Амьтан, зарим эд зүйлийн дүрс (shapes/) нь Google Noto Emoji-гийнх, Apache License 2.0
(shapes/LICENSE). Энд өнгийг нь өөрчилж, бусад зурагтай хослуулсан.
"""
import math, random, re, sys
from pathlib import Path

HERE = Path(__file__).parent
SHAPES = {
    'horse': '1f40e', 'rider': '1f3c7', 'camel': '1f42b', 'sheep': '1f411', 'rabbit': '1f407',
    'turtle': '1f422', 'deer': '1f98c', 'bird': '1f426', 'eagle': '1f985', 'swan': '1f9a2',
    'lion': '1f981', 'mouse': '1f401', 'bee': '1f41d', 'plane': '1f6e9',
    'ox': '1f402', 'lotus': '1fab7', 'car': '1f697', 'butterfly': '1f98b',
    'tiger': '1f405', 'dragon': '1f409', 'snake': '1f40d', 'monkey': '1f412', 'rooster': '1f413',
    'dog': '1f415', 'pig': '1f416', 'bow': '1f3f9', 'crown': '1f451',
}
_n = 0


def rgb(h):
    return [int(h[i:i + 2], 16) / 255 for i in (1, 3, 5)]


def mix(a, b, t):
    return '#' + ''.join('%02x' % round(255 * (x + (y - x) * t)) for x, y in zip(rgb(a), rgb(b)))


def shape(name, x, y, size, dark, light, flip=False, rot=0, op=1):
    """Дүрсийг хоёр өнгөөр будаж, төвийг нь (x, y)-д тавина."""
    global _n
    _n += 1
    svg = (HERE / 'shapes' / f'{SHAPES[name]}.svg').read_text()
    box = re.search(r'viewBox="([^"]+)"', svg)[1]
    body = svg[svg.index('>', svg.index('<svg')) + 1:svg.rindex('</svg>')]
    body = re.sub(r'\bid="([^"]+)"', rf'id="n{_n}\1"', body)
    body = re.sub(r'(url\(#|href="#)', rf'\g<1>n{_n}', body)
    d, l = rgb(dark), rgb(light)
    f = ''.join(f'<feFunc{c} type="table" tableValues="{d[i]:.3f} {l[i]:.3f}"/>' for i, c in enumerate('RGB'))
    return (f'<filter id="f{_n}" color-interpolation-filters="sRGB"><feColorMatrix type="saturate" values="0"/>'
            f'<feComponentTransfer>{f}</feComponentTransfer></filter>'
            f'<g opacity="{op}" transform="translate({x} {y}) rotate({rot}) scale({-1 if flip else 1} 1)">'
            f'<g filter="url(#f{_n})"><svg x="{-size / 2}" y="{-size / 2}" width="{size}" height="{size}" '
            f'viewBox="{box}">{body}</svg></g></g>')


def sky(a, b):
    global _n
    _n += 1
    return (f'<linearGradient id="g{_n}" x2="0" y2="1"><stop stop-color="{a}"/><stop offset="1" stop-color="{b}"/>'
            f'</linearGradient><rect width="400" height="600" fill="url(#g{_n})"/>')


def fade(c, h):
    global _n
    _n += 1
    return (f'<linearGradient id="g{_n}" x2="0" y2="1"><stop stop-color="{c}" stop-opacity=".75"/>'
            f'<stop offset="1" stop-color="{c}" stop-opacity="0"/></linearGradient><rect width="400" height="{h}" fill="url(#g{_n})"/>')


def circle(x, y, r, c, op=1, extra=''):
    return f'<circle cx="{x}" cy="{y}" r="{r}" fill="{c}" opacity="{op}" {extra}/>'


def path(d, c, op=1, stroke=None, w=0):
    s = f'stroke="{stroke}" stroke-width="{w}" stroke-linecap="round" stroke-linejoin="round"' if stroke else ''
    return f'<path d="{d}" fill="{c}" opacity="{op}" {s}/>'


def line(d, c, w, op=1):
    return path(d, 'none', op, c, w)


def rect(x, y, w, h, c, r=0, op=1, rot=0):
    return (f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="{r}" fill="{c}" opacity="{op}" '
            f'transform="rotate({rot} {x + w / 2} {y + h / 2})"/>')


def hill(y, amp, c, shift=0.0):
    pts = [(x, y + amp * math.sin(x / 400 * math.pi * 1.6 + shift)) for x in range(-10, 421, 10)]
    return path('M-10 600 ' + ' '.join(f'L{x} {v:.1f}' for x, v in pts) + ' L410 600Z', c)


def peaks(y, h, c, seed, n=5, snow=None):
    r = random.Random(seed)
    xs = [-30 + i * 460 / n for i in range(n + 1)]
    d, caps = f'M-40 600 L-40 {y}', ''
    for a, b in zip(xs, xs[1:]):
        t = h * (0.55 + 0.45 * r.random())
        m = (a + b) / 2 + r.uniform(-12, 12)
        d += f' L{a:.0f} {y} L{m:.0f} {y - t:.0f} L{b:.0f} {y}'
        if snow:
            k = 0.3
            l, q = m + (a - m) * k, m + (b - m) * k
            v = y - t + t * k
            caps += path(f'M{m:.0f} {y - t:.0f} L{l:.0f} {v:.0f} L{(l + m) / 2:.0f} {v - 7:.0f} L{m:.0f} {v + 6:.0f} '
                         f'L{(q + m) / 2:.0f} {v - 7:.0f} L{q:.0f} {v:.0f}Z', snow)
    return path(d + ' L440 600Z', c) + caps


def ger(x, y, s, wall='#f6ecdc', roof='#e2d2b8', band='#b5533c', door='#b5533c'):
    """y бол гэрийн ёроол."""
    p = lambda a, b: f'{x + a * s:.1f} {y + b * s:.1f}'
    return (path(f'M{p(-50, 0)} L{p(-50, -32)} L{p(50, -32)} L{p(50, 0)}Z', wall)
            + path(f'M{p(-55, -31)} Q{p(-30, -52)} {p(-10, -64)} L{p(10, -64)} Q{p(30, -52)} {p(55, -31)}Z', roof)
            + path(f'M{p(-11, -63)} Q{p(0, -73)} {p(11, -63)}Z', band)
            + path(f'M{p(-50, -31)} L{p(50, -31)} L{p(50, -26)} L{p(-50, -26)}Z', band)
            + path(f'M{p(-10, 0)} L{p(-10, -25)} L{p(10, -25)} L{p(10, 0)}Z', door))


def dots(n, seed, c, y0, y1, r0=1, r1=2.6, op=0.9):
    r = random.Random(seed)
    return ''.join(circle(round(r.uniform(5, 395)), round(r.uniform(y0, y1)), round(r.uniform(r0, r1), 1), c,
                          round(op * r.uniform(.5, 1), 2)) for _ in range(n))


def star(x, y, r, c, op=1):
    pts = [(x + (r if i % 2 == 0 else r * .42) * math.sin(i * math.pi / 5),
            y - (r if i % 2 == 0 else r * .42) * math.cos(i * math.pi / 5)) for i in range(10)]
    return path('M' + ' L'.join(f'{a:.1f} {b:.1f}' for a, b in pts) + 'Z', c, op)


def moon(x, y, r, c, bg):
    return circle(x, y, r, c) + circle(x + r * .42, y - r * .2, r * .86, bg)


def rays(x, y, r0, r1, n, c, w, op=1, a0=0, a1=360):
    out = ''
    for i in range(n):
        a = math.radians(a0 + (a1 - a0) * i / n)
        out += f'M{x + r0 * math.cos(a):.1f} {y + r0 * math.sin(a):.1f} L{x + r1 * math.cos(a):.1f} {y + r1 * math.sin(a):.1f} '
    return line(out, c, w, op)


def drop(x, y, s, c, op=1):
    return path(f'M{x} {y - 30 * s} C{x + 4 * s} {y - 14 * s} {x + 18 * s} {y - 2 * s} {x + 18 * s} {y + 10 * s} '
                f'A{18 * s} {18 * s} 0 0 1 {x - 18 * s} {y + 10 * s} C{x - 18 * s} {y - 2 * s} {x - 4 * s} {y - 14 * s} {x} {y - 30 * s}Z', c, op)


def grass(seed, c, y=600, n=40, h=50, w=3):
    r = random.Random(seed)
    d = ''
    for _ in range(n):
        x = r.uniform(0, 400)
        t = r.uniform(.5, 1) * h
        d += f'M{x:.0f} {y} Q{x:.0f} {y - t * .6:.0f} {x + r.uniform(-16, 16):.0f} {y - t:.0f} '
    return line(d, c, w)


def flower(x, y, r, petal, core, stem=None, h=90):
    out = line(f'M{x} {y} Q{x - 8} {y + h / 2} {x} {y + h}', stem, 4) if stem else ''
    for i in range(5):
        a = math.radians(i * 72 - 90)
        out += circle(round(x + r * .72 * math.cos(a), 1), round(y + r * .72 * math.sin(a), 1), r * .55, petal)
    return out + circle(x, y, r * .38, core)


def tree(x, y, s, crown, trunk='#5b4636', bare=False):
    out = line(f'M{x} {y} L{x} {y - 90 * s}', trunk, 9 * s)
    out += line(f'M{x} {y - 45 * s} L{x - 26 * s} {y - 78 * s} M{x} {y - 58 * s} L{x + 24 * s} {y - 90 * s}', trunk, 5 * s)
    if bare:
        return out + line(f'M{x} {y - 88 * s} L{x - 14 * s} {y - 112 * s} M{x} {y - 88 * s} L{x + 13 * s} {y - 116 * s}', trunk, 4 * s)
    return out + ''.join(circle(x + a * s, y + b * s, r * s, crown) for a, b, r in
                         ((-26, -86, 25), (24, -94, 25), (0, -112, 30), (0, -84, 27)))


def swallow(x, y, s, c, belly, rot=0, flip=False):
    return (f'<g transform="translate({x} {y}) rotate({rot}) scale({-s if flip else s} {s})">'
            + path('M44 -6 Q30 -18 12 -12 Q-14 -52 -62 -58 Q-34 -34 -22 -6 L-78 14 L-40 12 L-66 34 L-14 14 '
                   'Q-4 44 -22 78 Q18 48 22 12 Q40 10 44 -6Z', c)
            + path('M40 -2 Q24 14 -10 12 Q14 2 40 -2Z', belly) + circle(33, -7, 2.4, belly) + '</g>')


def candle(x, y, s, cup, glow, flame):
    return (circle(x, y - 62 * s, 70 * s, glow, .18) + circle(x, y - 62 * s, 42 * s, glow, .25)
            + path(f'M{x} {y - 100 * s} C{x + 22 * s} {y - 66 * s} {x + 14 * s} {y - 44 * s} {x} {y - 42 * s} '
                   f'C{x - 14 * s} {y - 44 * s} {x - 22 * s} {y - 66 * s} {x} {y - 100 * s}Z', flame)
            + path(f'M{x - 32 * s} {y - 38 * s} L{x + 32 * s} {y - 38 * s} Q{x + 28 * s} {y - 8 * s} {x + 7 * s} {y - 4 * s} '
                   f'L{x + 7 * s} {y + 16 * s} L{x + 22 * s} {y + 26 * s} L{x - 22 * s} {y + 26 * s} L{x - 7 * s} {y + 16 * s} '
                   f'L{x - 7 * s} {y - 4 * s} Q{x - 28 * s} {y - 8 * s} {x - 32 * s} {y - 38 * s}Z', cup))


C = {}


def cover(id):
    return lambda f: C.__setitem__(id, f) or f


# --- Монгол өгүүллэг ------------------------------------------------------------------


@cover('mn-khuuchin-khuu')
def _():  # хөмөрсөн тогооны доторх ертөнц, гадна нь шинэ нар
    return (sky('#7a2e2a', '#d9773f') + circle(320, 330, 62, '#ffd98a') + rays(320, 330, 78, 112, 18, '#ffd98a', 6, .8)
            + path('M30 505 Q30 270 200 270 Q370 270 370 505Z', '#2b2530')
            + path('M58 505 Q58 300 200 300 Q342 300 342 505Z', '#4a3f4d')
            + rect(180, 250, 40, 24, '#2b2530', 10) + rect(14, 498, 372, 16, '#2b2530', 8)
            + ger(200, 500, 1.35, '#cdbfae', '#a99a89', '#7a5a4a', '#5b4038') + rect(0, 512, 400, 90, '#5c2a26'))


@cover('mn-shuvuun-saaral')
def _():
    return (sky('#33475f', '#c98f7a') + circle(290, 300, 58, '#ffe3b8') + peaks(440, 90, '#6d6478', 3)
            + hill(470, 16, '#8a7466') + hill(520, 12, '#5d4f4c', 1)
            + shape('horse', 195, 425, 250, '#3f4650', '#eef1f4')
            + line('M300 470 L372 462 M318 494 L390 490 M296 516 L350 516', '#f3dcc4', 5, .7) + grass(4, '#463b3a', 600, 46, 60))


@cover('mn-soyolyg-gaikhav')
def _():
    wheel = lambda x: circle(x, 508, 44, 'none', 1, 'stroke="#3d2a20" stroke-width="9"') + rays(x, 508, 0, 42, 8, '#3d2a20', 5)
    return (sky('#28607a', '#a9cfd0') + circle(96, 350, 26, '#ffffff', .75) + circle(126, 340, 32, '#ffffff', .75) + circle(160, 352, 24, '#ffffff', .75)
            + shape('plane', 270, 268, 190, '#28333f', '#fff6dd', rot=8) + hill(505, 10, '#c9a66a') + rect(0, 545, 400, 60, '#a37f48')
            + rect(214, 452, 160, 22, '#6b4a34', 4) + rect(226, 418, 8, 40, '#6b4a34') + rect(290, 418, 8, 40, '#6b4a34') + rect(354, 418, 8, 40, '#6b4a34')
            + line('M214 470 L150 480', '#3d2a20', 8) + wheel(296) + shape('ox', 92, 470, 170, '#2e1f1a', '#b98d6a'))


@cover('mn-khudoo-tal')
def _():
    return (sky('#3c6e71', '#e8c98f') + circle(105, 330, 46, '#fff1c9') + peaks(430, 70, '#5e8b78', 8, 4)
            + hill(445, 18, '#7ba05f') + hill(500, 14, '#5a8450', 2) + shape('horse', 270, 430, 180, '#4c5560', '#e9edf0')
            + path('M118 520 L136 424 Q150 410 164 424 L184 520Z', '#a63a50') + rect(128, 462, 46, 9, '#f2c14e')
            + line('M162 436 L212 420', '#a63a50', 13) + circle(150, 398, 18, '#f0c9a4') + path('M130 394 Q132 370 152 370 Q172 372 171 394 L176 440 Q168 420 164 392 Q148 382 130 394Z', '#2a1d1d')
            + ''.join(flower(x, y, 11, c, '#ffe08a') for x, y, c in ((40, 540, '#fff'), (90, 560, '#f4a6b8'), (230, 548, '#fff'), (300, 562, '#f4a6b8'), (360, 540, '#fff')))
            + grass(6, '#3f6b3c', 600, 40, 40))


@cover('mn-lambugain-nulims')
def _():
    beads = ''.join(circle(round(200 + 108 * math.sin(math.radians(i * 15)), 1), round(385 - 108 * math.cos(math.radians(i * 15)), 1),
                           12 if i % 6 else 16, '#f1b24a' if i % 6 else '#fff0cf') for i in range(24))
    return (sky('#5a1f2b', '#a83e32') + rays(200, 385, 135, 330, 28, '#ffcf87', 3, .22) + beads
            + drop(200, 395, 2.3, '#bfe3f2') + path('M176 412 Q180 436 202 440', 'none', .9, '#ffffff', 6)
            + line('M200 493 L200 530', '#f1b24a', 5) + path('M186 530 L214 530 L220 575 L180 575Z', '#f1b24a'))


@cover('mn-tsagaan-sar')
def _():
    return (sky('#101c3d', '#3a5688') + dots(60, 4, '#ffffff', 170, 470) + moon(300, 270, 44, '#fff4d6', '#1f3059')
            + hill(480, 14, '#b9cbe6') + ger(150, 500, 1.6, '#f4f6fb', '#d8e1f0', '#8c2f39', '#8c2f39')
            + path('M137 500 L137 462 L163 462 L163 500Z', '#ffb84d') + hill(510, 8, '#eef4fc', 2)
            + drop(270, 420, .8, '#0c1226') + drop(312, 470, 1.05, '#0c1226') + drop(352, 408, .6, '#0c1226'))


@cover('mn-uzegdeegui-yum')
def _():
    return (sky('#2a0f16', '#b8402c') + circle(200, 330, 60, '#ffb35c') + line('M70 440 Q40 390 76 350 Q110 310 74 262 M330 430 Q372 380 332 330 Q306 296 338 250', '#1a0b10', 26, .5)
            + peaks(450, 130, '#4a1a20', 5, 4) + peaks(490, 70, '#30121a', 9, 6)
            + path('M170 470 Q250 500 180 530 Q120 560 210 600 L330 600 Q240 556 270 528 Q300 494 196 470Z', '#f4b48a')
            + shape('rider', 92, 492, 124, '#14070b', '#f0a878') + shape('rider', 335, 470, 84, '#14070b', '#e08a60'))


# --- Ардын үлгэр ------------------------------------------------------------------------


@cover('mn-erkhii-mergen')
def _():
    suns = ''.join(circle(round(200 + 160 * math.cos(math.radians(a))), round(400 - 175 * math.sin(math.radians(a))), 24, '#ffd45e')
                   + rays(round(200 + 160 * math.cos(math.radians(a))), round(400 - 175 * math.sin(math.radians(a))), 30, 40, 10, '#ffd45e', 4)
                   for a in range(12, 180, 26))
    return (sky('#8f2d1c', '#f08a3c') + suns + hill(520, 12, '#5e2417')
            + shape('bow', 200, 425, 190, '#3b140c', '#fff1cf', rot=-45) + rect(0, 560, 400, 40, '#43180f'))


@cover('mn-khukhuu-namjil')
def _():
    wing = ('M210 392 Q200 290 292 232 Q286 262 306 252 Q296 284 322 280 Q304 308 328 310 Q300 334 316 344 Q276 372 240 402Z')
    return (sky('#13204a', '#4c6fb0') + dots(55, 11, '#ffffff', 170, 520) + circle(120, 300, 50, '#f7efd2')
            + shape('horse', 195, 430, 260, '#0c0f1e', '#3c4a78') + path(wing, '#dfe8fb') + path('M224 390 Q226 320 280 270 M236 392 Q246 340 300 300 M246 394 Q264 358 306 332', 'none', .6, '#7f97cf', 5)
            + path('M0 560 Q60 525 120 555 Q190 520 250 556 Q320 526 400 560 L400 600 L0 600Z', '#dfe8fb', .85))


@cover('mn-temee-ever')
def _():
    return (sky('#8a4a22', '#f0b45f') + circle(330, 300, 40, '#fff0c4') + hill(465, 16, '#d08a42')
            + shape('camel', 130, 415, 200, '#5b2d14', '#ffe0a6', flip=True) + shape('deer', 300, 420, 165, '#5b2d14', '#ffd9a0')
            + rect(0, 505, 400, 95, '#2f7f8c') + line('M40 530 L130 530 M190 548 L300 548 M250 524 L360 524 M70 566 L170 566', '#9fd8d8', 5, .7))


@cover('mn-arvan-khoyor-jil')
def _():
    names = ['mouse', 'ox', 'tiger', 'rabbit', 'dragon', 'snake', 'horse', 'sheep', 'monkey', 'rooster', 'dog', 'pig']
    ring = ''
    for i, n in enumerate(names):
        a = math.radians(i * 30 - 90)
        x, y = round(200 + 134 * math.cos(a)), round(395 + 134 * math.sin(a))
        ring += circle(x, y, 27, '#f3d9a2' if i % 2 else '#d9563a')
        ring += shape(n, x, y, 40, '#4a1f16', '#fff8e6')
    return (sky('#2c3a63', '#7a4a5c') + circle(200, 395, 172, '#1f2947', .55) + ring + circle(200, 395, 84, '#f6b95a')
            + rays(200, 395, 90, 101, 24, '#f6b95a', 5) + shape('mouse', 200, 396, 116, '#4a1f16', '#fff8e6'))


@cover('mn-alun-goa')
def _():
    arrows = ''
    for i, x in enumerate((-46, -23, 0, 23, 46)):
        X = 200 + x
        arrows += line(f'M{X} 285 L{X} 535', '#f3e3c2', 9) + path(f'M{X} 238 L{X + 13} 290 L{X - 13} 290Z', '#d8dfe6')
        arrows += path(f'M{X} 548 L{X - 11} 562 L{X - 11} 508 L{X} 494 L{X + 11} 508 L{X + 11} 562Z', '#c8452f' if i % 2 else '#f0a63c')
    return (sky('#1d4a4a', '#5f8f6d') + circle(200, 400, 150, '#f0c96a', .28) + circle(200, 400, 108, '#f0c96a', .3) + arrows
            + rect(134, 392, 132, 34, '#8c2f39', 8) + path('M190 409 Q150 372 154 420 Q160 440 200 412 Q240 372 246 420 Q240 440 210 409Z', 'none', 1, '#ffd98a', 6))


@cover('mn-kharaatsai')
def _():
    return (sky('#1f6f8b', '#bfe0cf') + circle(90, 300, 36, '#fff3c4') + swallow(215, 350, 2.05, '#16233f', '#f7e4d2', -14)
            + shape('bee', 318, 485, 92, '#4a2c0a', '#ffd768', flip=False)
            + path('M0 600 L0 548 Q70 520 130 552 Q220 580 400 540 L400 600Z', '#3f7f5b') + grass(9, '#2f6547', 600, 40, 60))


@cover('mn-tuulai-arslan')
def _():
    return (sky('#3e5a2c', '#b9b04f') + path('M0 420 Q100 380 200 410 T400 400 L400 600 L0 600Z', '#5f7d34')
            + '<ellipse cx="215" cy="505" rx="160" ry="66" fill="#6a5a48"/><ellipse cx="215" cy="500" rx="134" ry="52" fill="#174a5a"/>'
            + shape('lion', 225, 500, 92, '#0f3947', '#6fb3b8', op=.95) + line('M110 498 Q140 488 160 500 M290 512 Q312 502 334 512', '#9fd8d8', 4, .7)
            + shape('rabbit', 96, 400, 140, '#5a4a3a', '#fffaf0', flip=True) + shape('lion', 305, 345, 158, '#4d2408', '#ffc861'))


# --- Дэлхийн сонгодог ---------------------------------------------------------------------


@cover('w-match-girl')
def _():
    return (sky('#0d1630', '#2c4470') + ''.join(rect(x, y, w, 600, '#111d3c') + rect(x + w / 2 - 9, y + 30, 18, 26, '#e8b45a', 2, .7) for x, y, w in ((0, 330, 80), (80, 380, 60), (290, 350, 60), (345, 300, 70)))
            + circle(206, 372, 135, '#ffb545', .13) + circle(206, 372, 92, '#ffb545', .2) + circle(206, 372, 52, '#ffd27a', .35)
            + path('M206 308 C240 356 232 396 206 402 C180 396 172 356 206 308Z', '#ff9f2e') + path('M206 344 C222 368 220 392 206 396 C192 392 190 368 206 344Z', '#fff2bf')
            + rect(200, 392, 12, 124, '#c99663', 3) + circle(206, 400, 11, '#6b2b1c') + hill(530, 10, '#c9d8ef', 1) + dots(70, 21, '#ffffff', 200, 590, 1.5, 4))


@cover('w-star-money')
def _():
    r = random.Random(5)
    fall = ''.join(star(r.randint(20, 380), r.randint(200, 420), r.randint(7, 15), '#ffd968', r.uniform(.7, 1)) for _ in range(20))
    return (sky('#1b2152', '#6a5aa0') + dots(40, 2, '#ffffff', 170, 480) + fall + hill(530, 12, '#2a2350')
            + path('M160 545 L186 440 Q200 424 214 440 L240 545Z', '#f4efff') + line('M188 454 L142 418 M212 454 L258 418', '#f4efff', 13)
            + circle(138, 415, 7, '#f0c9a4') + circle(262, 415, 7, '#f0c9a4') + circle(200, 414, 21, '#f0c9a4')
            + path('M178 416 Q176 388 200 388 Q224 388 222 416 L228 456 Q216 440 216 408 Q200 398 184 408 Q184 440 172 456Z', '#8a5a2b')
            + star(150, 385, 12, '#fff2b8') + star(252, 378, 12, '#fff2b8') + star(202, 350, 15, '#fff2b8') + line('M188 545 L188 566 M212 545 L212 566', '#f0c9a4', 8))


@cover('w-aesop')
def _():
    return (sky('#7a5a1e', '#e9c46a') + circle(320, 300, 38, '#fff3c9') + hill(440, 26, '#a7a04a', 3) + hill(500, 12, '#6f7f3a', 1)
            + path('M0 560 Q130 470 400 530 L400 556 Q150 505 0 600Z', '#f3dfae') + shape('rabbit', 300, 430, 112, '#7a5636', '#fff8ea', flip=True)
            + shape('turtle', 145, 470, 190, '#33401c', '#e3dc8c', flip=True) + rect(352, 440, 6, 100, '#4a3418') + path('M358 440 L392 454 L358 470Z', '#c0392b'))


@cover('w-tolstoi')
def _():
    plum = lambda x, y, r: (circle(x, y, r, '#4b2a63') + path(f'M{x} {y - r} Q{x - r * .5} {y} {x} {y + r}', 'none', .7, '#7d55a0', 4)
                            + circle(round(x - r * .4), round(y - r * .4), r * .16, '#d9c2ee', .8) + line(f'M{x} {y - r} Q{x + 4} {y - r - 14} {x + 14} {y - r - 20}', '#4a3a20', 5))
    return (sky('#8a3b2f', '#d98a55') + rect(0, 480, 400, 120, '#f1e1c6') + ''.join(rect(x, 480, 26, 120, '#c8452f', 0, .5) for x in range(10, 400, 60)) + rect(0, 520, 400, 24, '#c8452f', 0, .5)
            + plum(150, 420, 44) + plum(250, 420, 44) + plum(200, 392, 46) + path('M212 326 Q250 296 288 318 Q256 350 212 326Z', '#6f9a4a')
            + '<ellipse cx="200" cy="462" rx="150" ry="24" fill="#fffaf0"/>' + path('M70 462 Q90 520 200 520 Q310 520 330 462 Q300 486 200 486 Q100 486 70 462Z', '#dfe8f2'))


@cover('w-chekhov')
def _():
    text = ''.join(rect(108 + (i % 2) * 98, 372 + (i // 2) * 15, 84, 6, '#8b8577', 2) for i in range(18) if i not in (1, 3, 5, 7, 9))
    return (sky('#24435c', '#d6a35c') + rays(200, 395, 150, 330, 22, '#fff1c4', 7, .2)
            + f'<g transform="rotate(-9 200 410)">{rect(92, 290, 216, 250, "#c9bfa8", 3)}{rect(86, 284, 216, 250, "#fbf5e6", 3)}'
            + rect(104, 300, 180, 30, '#2f2a26', 2) + rect(108, 342, 172, 7, '#8b8577', 2) + rect(108, 355, 120, 7, '#8b8577', 2) + text
            + rect(206, 374, 80, 72, '#b9ad93', 2) + circle(246, 400, 13, '#5b4a3a') + path('M224 446 Q226 416 246 416 Q266 416 268 446Z', '#5b4a3a')
            + path('M100 452 Q96 424 150 426 Q206 428 200 462 Q196 494 146 490 Q100 488 100 452Z', 'none', 1, '#2468c4', 6) + '</g>'
            + ''.join(rect(x, y, 9, 18, c, 2, 1, a) for x, y, c, a in ((40, 330, '#e2563b', 30), (346, 300, '#ffd25e', -25), (360, 470, '#e2563b', 50), (30, 480, '#ffd25e', 15), (330, 545, '#fff', 70), (64, 555, '#fff', -40))))


@cover('w-happy-prince')
def _():
    return (sky('#1a2a57', '#c77b58') + circle(110, 330, 46, '#ffe0a3') + ''.join(rect(x, y, w, 600, '#26305a') for x, y, w in ((0, 470, 70), (60, 440, 44), (300, 455, 50), (340, 420, 60))) + path('M60 440 L82 404 L104 440Z M300 455 L325 420 L350 455Z', '#26305a')
            + rect(172, 470, 76, 130, '#6f6a80') + rect(160, 458, 100, 16, '#8d88a0', 3)
            + path('M178 460 L184 372 Q186 346 210 346 Q234 346 236 372 L242 460Z', '#f2b63d') + path('M184 372 Q152 410 160 460 L180 460Z', '#d8932a')
            + circle(210, 322, 23, '#f7c95a') + path('M188 306 L188 284 L199 296 L210 278 L221 296 L232 284 L232 306Z', '#ffe08a')
            + circle(202, 322, 3.4, '#2456b8') + circle(218, 322, 3.4, '#2456b8') + line('M240 376 L262 456', '#dfe6f2', 7) + circle(241, 380, 7, '#c8283c')
            + swallow(312, 320, .95, '#10182f', '#f7e4d2', -12, True))


@cover('w-magi')
def _():
    chain = ''.join(circle(round(112 + 62 * math.cos(math.radians(a))), round(338 - 78 * math.sin(math.radians(a))), 5, 'none', 1, 'stroke="#ffd98a" stroke-width="3.4"') for a in range(-60, 200, 13))
    teeth = ''.join(rect(214 + i * 13, 452, 7, 74, '#d98b4a', 3) for i in range(12))
    return (sky('#4a1430', '#9c3550') + dots(46, 8, '#ffffff', 180, 580, 1.5, 3.4, .7) + chain
            + circle(140, 440, 72, '#f2b63d') + circle(140, 440, 58, '#fff8e6') + rect(130, 352, 20, 20, '#f2b63d', 5)
            + rays(140, 440, 46, 54, 12, '#5b2b1c', 4) + line('M140 440 L140 402 M140 440 L166 452', '#5b2b1c', 6) + circle(140, 440, 6, '#5b2b1c')
            + path('M206 456 Q206 404 292 404 Q376 404 376 456Z', '#b8652e') + rect(206, 446, 170, 16, '#b8652e', 4) + teeth
            + ''.join(circle(x, y, 7, c) for x, y, c in ((240, 430, '#8fe0ff'), (291, 420, '#ffe08a'), (342, 430, '#8fe0ff'))))


@cover('w-gibran')
def _():
    return (sky('#241a4a', '#7a5a9a') + dots(50, 14, '#ffffff', 170, 430) + moon(310, 270, 38, '#ffeebb', '#3b2c66')
            + shape('crown', 200, 372, 124, '#8a4a12', '#ffe28a') + hill(540, 6, '#1f1738')
            + rect(110, 452, 180, 100, '#a08fb8', 8) + ''.join(rect(114 + (i % 4) * 44 + (12 if (i // 4) % 2 else 0) - (0 if i % 4 else 0), 474 + (i // 4) * 25, 36, 19, '#7f6e9c', 4) for i in range(12) if not (i // 4 == 1 and i % 4 == 3))
            + '<ellipse cx="200" cy="454" rx="100" ry="23" fill="#c6b8da"/><ellipse cx="200" cy="454" rx="80" ry="15" fill="#1c2f6b"/>' + line('M160 454 L190 454 M206 459 L236 459', '#8fb4ff', 3))


# --- Яруу найраг ----------------------------------------------------------------------------


@cover('mn-minii-nutag')
def _():
    return (sky('#1f5fa8', '#bfe0ee') + circle(300, 270, 38, '#fff3c4') + peaks(430, 150, '#5d86b8', 2, 4, '#f7fbff') + peaks(450, 80, '#41699b', 6, 6)
            + hill(455, 12, '#7fae5f') + path('M230 452 Q330 482 220 506 Q90 536 200 600 L350 600 Q200 540 300 512 Q390 478 250 452Z', '#cfeaf6')
            + hill(560, 10, '#4f8a4a', 2.4) + ger(110, 520, .85) + shape('eagle', 150, 300, 92, '#1b2c45', '#e8eef6'))


@cover('mn-durvun-tsag')
def _():
    cols = (('#3f7f8c', '#8fc79a', '#f4a6c0'), ('#2f74a8', '#5fa04a', '#3f8a3a'), ('#b5652a', '#e0a94a', '#e2662c'), ('#33476f', '#e6eff9', None))
    out = ''
    for i, (a, b, c) in enumerate(cols):
        x = i * 100
        out += rect(x, 0, 100, 600, a) + rect(x, 500, 100, 100, b) + tree(x + 50, 512, 1.05, c or '#fff', '#4a3428', c is None)
    fall = ''.join(rect(x, y, 9, 9, '#ffcf6a', 3, 1, 40) for x, y in ((214, 440), (284, 462), (226, 490), (272, 522), (246, 540)))
    snow = ''.join(circle(x, y, 3.4, '#fff') for x, y in ((315, 300), (340, 340), (378, 320), (322, 392), (384, 410), (360, 270), (330, 450), (386, 470)))
    buds = ''.join(circle(x, y, 4, '#ffe0ea') for x, y in ((18, 470), (84, 482), (30, 530), (70, 540)))
    return out + circle(150, 300, 24, '#ffe28a') + rays(150, 300, 30, 40, 10, '#ffe28a', 4) + fall + snow + buds + fade('#20304f', 330)


@cover('mn-od')
def _():
    return (sky('#0b1030', '#3a2550') + dots(110, 31, '#ffffff', 20, 590, .8, 2.8) + circle(215, 390, 118, '#c2502e') + path('M103 354 Q200 330 326 350 Q336 372 332 388 Q210 362 98 392 Q98 372 103 354Z', '#e07a48', .8)
            + path('M106 432 Q220 408 326 432 Q316 452 306 464 Q220 444 118 458Z', '#8f3520', .8) + circle(170, 335, 13, '#8f3520', .7) + circle(262, 402, 18, '#8f3520', .6) + circle(205, 482, 10, '#e07a48', .8)
            + f'<ellipse cx="215" cy="390" rx="176" ry="36" fill="none" stroke="#ffd9a8" stroke-width="3" opacity=".55" stroke-dasharray="4 12" transform="rotate(-16 215 390)"/>' + circle(48, 440, 14, '#5fa8d8') + star(330, 235, 11, '#fff2b8') + star(70, 270, 8, '#fff2b8'))


@cover('mn-khenz-khurga')
def _():
    return (sky('#4f7f4a', '#cfe08f') + hill(470, 16, '#86ad4f') + ''.join(shape('sheep', x, y, 58, '#5d6a50', '#f0f4e4', op=.75) for x, y in ((60, 440), (330, 425), (270, 446)))
            + hill(520, 12, '#5f8f3f', 2) + shape('sheep', 200, 455, 205, '#3b2f2a', '#ffffff') + ''.join(flower(x, y, 11, '#ffffff', '#ffd25e') for x, y in ((40, 548), (110, 572), (300, 566), (365, 545))) + grass(3, '#3f6d2e', 600, 44, 44))


@cover('mn-yanag')
def _():
    return (sky('#6a2a50', '#e79a8a') + circle(200, 340, 74, '#ffe3c4') + rect(0, 460, 400, 140, '#8a3f63')
            + shape('swan', 118, 415, 165, '#a8607a', '#ffffff', flip=True) + shape('swan', 282, 415, 165, '#a8607a', '#ffffff')
            + line('M50 512 L180 512 M220 530 L350 530 M110 552 L260 552', '#f7c2b8', 5, .6))


@cover('mn-nuuts-yanag')
def _():
    return (sky('#1c1536', '#4a2a55') + circle(200, 285, 50, '#f5e8c8') + dots(40, 17, '#ffffff', 170, 420) + candle(132, 520, 1.25, '#d9a441', '#ffb545', '#ffd778') + candle(268, 520, 1.25, '#d9a441', '#ffb545', '#ffd778')
            + rect(0, 550, 400, 50, '#120d24'))


@cover('mn-ider-khoyor')
def _():
    heart = lambda x, y, s, c: path(f'M{x} {y + 34 * s} C{x - 58 * s} {y - 8 * s} {x - 30 * s} {y - 46 * s} {x} {y - 16 * s} C{x + 30 * s} {y - 46 * s} {x + 58 * s} {y - 8 * s} {x} {y + 34 * s}Z', c)
    toono = circle(200, 395, 138, 'none', 1, 'stroke="#f0b45a" stroke-width="20"') + circle(200, 395, 80, 'none', 1, 'stroke="#f0b45a" stroke-width="12"') + rays(200, 395, 80, 130, 8, '#f0b45a', 10) + rays(200, 395, 150, 230, 32, '#b5533c', 9)
    return sky('#5a1c2e', '#8f3040') + circle(200, 395, 138, '#8ecbe8') + toono + heart(180, 392, .95, '#ffffff') + heart(224, 400, .95, '#ff6f7d')


@cover('mn-als-gazar')
def _():
    geese = ''.join(line(f'M{x - 17 * s} {y - 9 * s} Q{x - 7 * s} {y - 11 * s} {x} {y} Q{x + 7 * s} {y - 11 * s} {x + 17 * s} {y - 9 * s}', '#2a2438', 5 * s) for x, y, s in ((200, 250, 1.3), (162, 270, 1.1), (240, 268, 1.1), (126, 292, 1), (278, 288, 1), (92, 316, .9), (314, 310, .9)))
    return (sky('#3a4a78', '#f0a868') + geese + circle(200, 420, 58, '#ffe3a8') + peaks(450, 70, '#8a6a7a', 12, 5) + hill(450, 8, '#b98a55') + rect(0, 500, 400, 100, '#9a6f42')
            + path('M196 452 Q240 480 170 506 Q90 540 130 600 L290 600 Q210 540 236 506 Q268 474 204 452Z', '#f3dcb0') + grass(8, '#6b4a2a', 600, 26, 70)
            + path('M262 540 L270 496 Q278 488 286 496 L294 540Z', '#2f4a6b') + circle(278, 480, 11, '#f0c9a4') + path('M264 478 L292 478 L278 460Z', '#2a2438') + rect(286, 500, 14, 22, '#c8452f', 4))


@cover('mn-tsenkherlen')
def _():
    f = ''.join(flower(x, y, 19, c, '#ffe08a', '#2f6b55', 600 - y) for x, y, c in ((60, 505, '#ffffff'), (120, 540, '#8fb8ff'), (185, 512, '#ffb3cc'), (250, 545, '#ffffff'), (310, 508, '#8fb8ff'), (362, 540, '#ffb3cc')))
    return sky('#1d4f86', '#a7d3e6') + peaks(400, 130, '#7fb0d6', 21, 3) + peaks(440, 120, '#5a90c4', 22, 4) + peaks(490, 110, '#3a6fa6', 23, 5) + hill(520, 14, '#3f8a6a') + f


@cover('mn-guanzny-khuukhen')
def _():
    return (sky('#1a1c33', '#3d2a45') + rect(40, 250, 130, 160, '#0e1530', 6) + rect(102, 250, 6, 160, '#6b4a55') + rect(40, 326, 130, 6, '#6b4a55') + moon(76, 288, 14, '#ffeebb', '#0e1530')
            + line('M280 0 L280 268', '#0f0c18', 5) + path('M236 306 Q240 266 280 264 Q320 266 324 306Z', '#d9563a') + path('M236 306 L324 306 L392 480 L168 480Z', '#ffcf6a', .22) + circle(280, 309, 13, '#fff2bf')
            + rect(0, 480, 400, 18, '#8a4a35') + rect(0, 498, 400, 102, '#5b2d28') + path('M226 480 L230 430 Q230 416 240 410 L240 384 L256 384 L256 410 Q266 416 266 430 L270 480Z', '#4f8a6a') + rect(238, 374, 20, 12, '#e8d9b8', 2) + rect(231, 438, 35, 24, '#f3e3c2', 2)
            + path('M292 480 L286 430 L326 430 L320 480Z', '#cfe6f2', .8) + path('M291 474 L288 450 L324 450 L321 474Z', '#e9a13b') + '<ellipse cx="130" cy="474" rx="56" ry="10" fill="#f3efe6"/>' + path('M90 470 Q100 430 130 432 Q160 430 170 470Z', '#f0c98a') + line('M112 420 Q104 404 114 392 M132 418 Q124 400 134 386 M150 420 Q142 404 152 392', '#ffffff', 4, .5))


@cover('mn-shansonet')
def _():
    return (sky('#2f7a78', '#f3d58a') + circle(85, 310, 36, '#fff3c4') + tree(300, 480, 1.5, '#4f8a4a') + tree(372, 485, 1.2, '#3f7a42') + tree(238, 478, 1.05, '#67a052')
            + hill(480, 5, '#8fb35a') + rect(0, 505, 400, 34, '#6a6470') + line('M10 522 L390 522', '#f3e3c2', 4, .8) + shape('car', 130, 470, 170, '#3a1210', '#ffd9c9')
            + rect(0, 540, 400, 60, '#3f93b0') + line('M30 556 L120 556 M170 566 L280 566 M260 552 L360 552', '#bfe6ee', 4, .8)
            + ''.join(circle(x, y, 7, '#24383a') + line(f'M{x + 6} {y} L{x + 6} {y - 28} L{x + 18} {y - 22}', '#24383a', 4) for x, y in ((170, 372), (205, 340), (140, 345))))


@cover('mn-uvchtunii-duu')
def _():
    return (sky('#24505a', '#86b3a6') + rect(0, 520, 400, 80, '#e8dcc6') + rect(110, 330, 120, 194, '#a5562e', 16) + rect(136, 290, 68, 46, '#a5562e', 6) + rect(130, 270, 80, 28, '#2f2a30', 5)
            + rect(110, 392, 120, 88, '#fbf5e6') + rect(161, 404, 18, 62, '#c8323c', 3) + rect(139, 426, 62, 18, '#c8323c', 3) + rect(122, 345, 10, 40, '#ffffff', 5, .35)
            + rect(280, 300, 26, 190, '#f7fbff', 13) + rect(289, 360, 8, 120, '#c8323c', 4) + circle(293, 494, 21, '#c8323c') + line('M306 330 L318 330 M306 354 L314 354 M306 378 L318 378 M306 402 L314 402 M306 426 L318 426', '#24505a', 4)
            + rect(40, 512, 44, 20, '#ffffff', 10, 1, -14) + rect(40, 512, 22, 20, '#e8794a', 10, 1, -14) + circle(262, 540, 12, '#ffffff') + circle(350, 536, 12, '#ffd9a8'))


@cover('mn-urgui-bol-bayan')
def _():
    return (sky('#1f6b5c', '#b7d98f') + rays(200, 385, 126, 330, 24, '#fff6c9', 9, .28) + path('M200 500 C40 395 92 268 200 340 C308 268 360 395 200 500Z', '#e2513f')
            + line('M84 408 L150 408 L170 368 L198 452 L222 384 L236 408 L318 408', '#ffffff', 9) + line('M200 340 Q198 300 206 270', '#2f5a2a', 8)
            + path('M206 282 Q238 238 284 254 Q262 298 206 282Z', '#5f9a3a') + path('M204 296 Q166 262 130 284 Q160 318 204 296Z', '#76b04a') + hill(555, 8, '#2f7a4a'))


@cover('mn-dorno-salkhi')
def _():
    return (sky('#2b4668', '#4a6a88') + rect(110, 210, 180, 270, '#e9dcc6', 4) + rect(122, 222, 156, 246, '#ffd9a8') + circle(222, 330, 30, '#fff3c9') + path('M122 420 Q170 396 210 416 T278 404 L278 468 L122 468Z', '#8fae6a') + rect(196, 222, 8, 246, '#e9dcc6') + rect(122, 338, 156, 8, '#e9dcc6')
            + path('M96 200 L190 200 Q168 290 86 360 Q46 400 20 470 Q50 330 96 200Z', '#f4b8b0', .95) + path('M304 200 L210 200 Q240 300 330 350 Q380 390 392 470 Q360 320 304 200Z', '#e89a98', .95)
            + rect(80, 192, 240, 12, '#7a4a35', 5) + rect(92, 480, 216, 16, '#c9b592', 3)
            + line('M20 520 Q90 496 150 520 T280 516 Q320 506 318 530 Q310 546 296 534 M80 560 Q160 536 230 558 T380 552', '#dcebf5', 6, .75) + shape('butterfly', 320, 430, 76, '#4a2a55', '#ffd9e6', rot=18))


@cover('mn-terguulegch-tsetseg')
def _():
    b = lambda x, y, r: flower(x, y, r, '#ffd3de', '#e2566f')
    return (sky('#4f6d8f', '#c4d6e6') + dots(60, 41, '#ffffff', 170, 590, 2, 5) + line('M-10 560 Q90 520 150 440 Q210 360 340 300 M150 440 Q230 430 300 470 M225 368 Q220 310 252 262 M70 528 Q60 460 88 410', '#4a2f2c', 13)
            + line('M20 538 Q100 500 146 432 Q206 350 336 292 M160 430 Q232 420 296 458', '#ffffff', 7, .95)
            + b(340, 296, 30) + b(252, 256, 25) + b(300, 470, 32) + b(88, 404, 27) + b(212, 372, 29) + b(150, 446, 23) + circle(262, 330, 9, '#f2a5b8') + circle(110, 474, 9, '#f2a5b8') + circle(240, 440, 9, '#f2a5b8'))


@cover('mn-chiglersen-setgel')
def _():
    notes = ''.join(circle(x, y, 9, '#ffe1a0', .9) + line(f'M{x + 8} {y} L{x + 8} {y - 36} L{x + 24} {y - 28}', '#ffe1a0', 5, .9) for x, y in ((80, 330), (320, 300), (338, 420), (62, 450)))
    return (sky('#20324f', '#5a5a80') + circle(200, 400, 160, '#ffcf87', .12) + notes + path('M150 420 L250 420 L276 548 L124 548Z', '#2f7a5a') + path('M160 432 L240 432 L262 538 L138 538Z', '#3f9a70')
            + rect(191, 262, 18, 166, '#6b3a22', 4) + line('M195 290 L190 536 M205 290 L210 536', '#f7f0e0', 3) + rect(170, 506, 60, 8, '#6b3a22', 3)
            + path('M184 276 Q178 238 196 218 L192 204 L204 212 Q228 214 238 244 L230 254 L212 246 Q216 262 212 278Z', '#8a5230') + circle(213, 230, 3, '#20324f') + line('M168 292 L190 292 M210 306 L232 306', '#6b3a22', 9)
            + line('M110 520 Q200 440 306 470', '#d9a05a', 6) + line('M112 526 Q205 462 306 474', '#f7f0e0', 3))


@cover('mn-ulemjiin-chanar')
def _():
    return (sky('#54305f', '#e58f9a') + circle(200, 330, 84, '#ffe9c9', .9) + rect(0, 470, 400, 130, '#3f5a80') + shape('lotus', 200, 415, 210, '#b03a68', '#fff4f2')
            + ''.join(f'<ellipse cx="{x}" cy="{y}" rx="{r}" ry="{r * .26}" fill="{c}"/>' for x, y, r, c in ((90, 520, 64, '#4f8f72'), (316, 516, 70, '#5f9f80'), (200, 556, 60, '#3f7f66')))
            + line('M20 492 L70 492 M330 490 L385 490 M250 540 L300 540', '#bcd3ea', 4, .6) + shape('bird', 86, 300, 78, '#3a2a50', '#e8d9f0', flip=True))


@cover('mn-ertnii-yeruul')
def _():
    def banner(x, y, s):
        hair = ''.join(line(f'M{x + a * s} {y} Q{x + a * 1.5 * s} {y + 60 * s} {x + a * 1.2 * s} {y + (105 - abs(a) * .5) * s}', '#f7f3ea' if i % 2 else '#e3dccb', 9 * s) for i, a in enumerate(range(-34, 35, 8)))
        return (rect(x - 4 * s, y - 20 * s, 8 * s, 600, '#7a3a22') + hair + rect(x - 40 * s, y - 14 * s, 80 * s, 18 * s, '#f0b43c', 6)
                + path(f'M{x} {y - 88 * s} Q{x + 22 * s} {y - 50 * s} {x + 6 * s} {y - 14 * s} L{x - 6 * s} {y - 14 * s} Q{x - 22 * s} {y - 50 * s} {x} {y - 88 * s}Z', '#f0b43c'))
    return (sky('#14407a', '#7fb8de') + circle(200, 350, 110, '#ffe08a', .35) + hill(520, 14, '#4f8a4a') + banner(72, 380, .72) + banner(328, 380, .72) + banner(200, 335, 1.12) + hill(565, 8, '#3a6f3a', 2))


def svg(id):
    return ('<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" '
            f'viewBox="0 0 400 600" width="400" height="600">{C[id]()}</svg>')


if __name__ == '__main__':
    out = Path(sys.argv[1])
    out.mkdir(parents=True, exist_ok=True)
    for id in C:
        (out / f'{id}.svg').write_text(svg(id))
    print(len(C), 'covers')
