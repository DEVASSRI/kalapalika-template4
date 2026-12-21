"""Draws the product pictures in assets/products/ from the kit artwork.
Run: python3 source/artwork.py   (from the template4 folder)
To use a real photo instead, change the picture's file name in source/build.py."""
import os, random, re
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
RED, DEEP, CREAM, GOLD, DGOLD, SAND, CLAY = "#7E1A26", "#5F111B", "#F7EFE2", "#D9B25C", "#A97B24", "#E3D5BD", "#B98B5E"

def kit(name, x, y, w=None, h=None):
    """Place a kit SVG, always at its own proportions."""
    s = open(f"{ROOT}/assets/brand/{name}.svg").read()
    vw, vh = map(float, re.search(r'viewBox="0 0 ([\d.]+) ([\d.]+)"', s).groups())
    if w is None: w = h * vw / vh
    else: h = w * vh / vw
    inner = re.sub(r"<title>.*?</title>", "", s[s.index(">") + 1:s.rindex("</svg>")], flags=re.S)
    return f'<svg x="{x:.1f}" y="{y:.1f}" width="{w:.1f}" height="{h:.1f}" viewBox="0 0 {vw} {vh}">{inner}</svg>'

def save(name, w, h, body, label):
    open(f"{ROOT}/assets/products/{name}.svg", "w").write(
        f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {w} {h}" width="{w}" height="{h}" role="img" aria-label="{label}">{body}</svg>')

def aala(x, y, w, h, fill):
    """The lamp niche from the h of the logo."""
    a = w * .62                       # height of the arched part
    c = x + w / 2
    return (f'<path fill="{fill}" d="M{x} {y+h}V{y+a:.1f}C{x} {y+a*.62:.1f} {x+w*.14:.1f} {y+a*.48:.1f} {x+w*.27:.1f} {y+a*.33:.1f}'
            f'C{x+w*.38:.1f} {y+a*.2:.1f} {x+w*.46:.1f} {y+a*.12:.1f} {c} {y}'
            f'C{x+w*.54:.1f} {y+a*.12:.1f} {x+w*.62:.1f} {y+a*.2:.1f} {x+w*.73:.1f} {y+a*.33:.1f}'
            f'C{x+w*.86:.1f} {y+a*.48:.1f} {x+w} {y+a*.62:.1f} {x+w} {y+a:.1f}V{y+h}Z"/>')

def shade(cx, y, rx, op=.22):
    return f'<ellipse cx="{cx}" cy="{y}" rx="{rx}" ry="{rx*.075:.1f}" fill="#3a2320" opacity="{op}"/>'

def box(kind, x, base, w):
    """Box standing on `base`, front face w wide."""
    name, r, side, top = {"honey": ("honey-oats-box-front", 470/330, DEEP, "#932534"),
                          "cinnamon": ("orange-cinnamon-box-front", 400/250, "#D8C6A6", "#FFFAF0")}[kind]
    h, d = w * r, w * .16
    y, u = base - h, d * .55
    return (shade(x + w*.56, base, w*.66)
            + f'<path fill="{side}" d="M{x+w} {y}l{d} {-u}v{h}l{-d} {u}Z"/><path fill="{top}" d="M{x} {y}l{d} {-u}h{w}l{-d} {u}Z"/>'
            + kit(name, x, y, w=w))

TONES = {"honey": ("#E4CD9D", "#F0DFB8", "#CDB27C", ["#B58F4E", "#C9A667", "#A27C3E"]),
         "cinnamon": ("#D9955A", "#E8B07C", "#BC7840", ["#8A4A22", "#A65F2E", "#F0C08C"])}

def specks(kind, seed, inside, n, box_):
    rnd, out = random.Random(seed), []
    x0, y0, x1, y1 = box_
    while len(out) < n:
        x, y = rnd.uniform(x0, x1), rnd.uniform(y0, y1)
        if not inside(x, y): continue
        c, a = rnd.choice(TONES[kind][3]), rnd.randint(0, 180)
        rx, ry = (rnd.uniform(3, 5.5), rnd.uniform(1.5, 2.4)) if kind == "honey" else (rnd.uniform(1, 2.4),) * 2
        out.append(f'<ellipse cx="{x:.1f}" cy="{y:.1f}" rx="{rx:.1f}" ry="{ry:.1f}" fill="{c}" transform="rotate({a} {x:.1f} {y:.1f})"/>')
    return "".join(out)

def bar(kind, x, base, w, band=True):
    body, top, side, _ = TONES[kind]
    h, d = w * .56, w * .2
    y, u = base - h, d * .6
    s = shade(x + w*.58, base, w*.66)
    s += f'<path fill="{side}" d="M{x+w} {y}l{d} {-u}v{h}l{-d} {u}Z"/><path fill="{top}" d="M{x} {y}l{d} {-u}h{w}l{-d} {u}Z"/><rect x="{x}" y="{y}" width="{w}" height="{h}" fill="{body}"/>'
    s += specks(kind, 7, lambda a, b: True, 46, (x+6, y+6, x+w-6, y+h-6))
    if band:
        bw = w * .4; bx = x + w*.3
        s += f'<path fill="#932534" d="M{bx} {y}l{d} {-u}h{bw}l{-d} {u}Z"/><rect x="{bx}" y="{y}" width="{bw}" height="{h}" fill="{RED}"/>'
        ww = bw * .62; s += kit("deh-wordmark-on-red", bx + (bw-ww)/2, y + h*.5 - ww*.36, w=ww)
    return s

def oval(kind, cx, base, w):
    body, top, side, _ = TONES[kind]
    rx, ry, t = w/2, w*.3, w*.16
    cy = base - ry - t
    s = shade(cx, base - 3, w*.54)
    s += f'<path fill="{side}" d="M{cx-rx} {cy}v{t}a{rx} {ry} 0 0 0 {w} 0v{-t}Z"/><ellipse cx="{cx}" cy="{cy}" rx="{rx}" ry="{ry}" fill="{body}"/>'
    s += f'<ellipse cx="{cx}" cy="{cy}" rx="{rx*.86:.1f}" ry="{ry*.82:.1f}" fill="none" stroke="{top}" stroke-width="{w*.018:.1f}"/>'
    return s + specks(kind, 3, lambda a, b: ((a-cx)/(rx*.78))**2 + ((b-cy)/(ry*.74))**2 < 1, 34, (cx-rx, cy-ry, cx+rx, cy+ry))

def orange(cx, cy, r):
    seg = "".join(f'<path transform="rotate({i*45} {cx} {cy})" fill="#E79A45" d="M{cx} {cy-r*.1:.1f}L{cx-r*.27:.1f} {cy-r*.72:.1f}Q{cx} {cy-r*.9:.1f} {cx+r*.27:.1f} {cy-r*.72:.1f}Z"/>' for i in range(8))
    return f'<circle cx="{cx}" cy="{cy}" r="{r}" fill="#D57E2B"/><circle cx="{cx}" cy="{cy}" r="{r*.88:.1f}" fill="#FBE3BD"/>{seg}'

def cinnamon(x, y, l, a):
    return (f'<g transform="rotate({a} {x} {y})"><rect x="{x}" y="{y}" width="{l}" height="{l*.13:.1f}" rx="{l*.06:.1f}" fill="#8A4A22"/>'
            f'<rect x="{x}" y="{y+l*.1:.1f}" width="{l}" height="{l*.13:.1f}" rx="{l*.06:.1f}" fill="#73391A"/></g>')

def oats(x, y, n=9):
    r = random.Random(4)
    return "".join(f'<ellipse cx="{x+r.uniform(-46,46):.0f}" cy="{y+r.uniform(-9,9):.0f}" rx="9" ry="4.5" fill="#E9CF97" stroke="#B58F4E" stroke-width="1.5"/>' for _ in range(n))

BUTTER = {"honey": ("#EBD9AE", GOLD), "cinnamon": ("#DDB38C", "#8A4A22"), "mango": ("#F0C673", "#D57E2B")}
def jar(kind, cx, base, w):
    cream, _ = BUTTER[kind]
    h, lid = w * .74, w * .2
    x, y = cx - w/2, base - h
    lw = w * .62
    s = shade(cx, base, w*.6) + f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="{w*.09:.1f}" fill="{cream}"/>'
    s += f'<rect x="{cx-lw/2}" y="{y+h*.09:.1f}" width="{lw}" height="{h*.82:.1f}" fill="{CREAM}"/>'
    lh = h * .68; s += kit("deh-stacked-on-cream", cx - lh*.3385, y + h*.16, h=lh)
    s += f'<rect x="{x-w*.02:.1f}" y="{y-lid:.1f}" width="{w*1.04:.1f}" height="{lid+2:.1f}" rx="{w*.025:.1f}" fill="{RED}"/>'
    sw = w * .98; return s + kit("deh-border-strip", cx - sw/2, y - lid/2 - sw*30/324/2, w=sw)

def room(wall, niche, body):
    """Square picture: one niche in a plain wall."""
    return f'<rect width="640" height="640" fill="{wall}"/>' + aala(90, 40, 460, 540, niche) + body

INNER = "#D2BB93"
if __name__ == "__main__":
    H, C = (SAND, INNER), (CLAY, "#D9BC94")
    save("honey-oats-box", 640, 640, room(*H, box("honey", 200, 548, 226) + oats(490, 568)), "Honey and Oats Soap box, 100 g")
    save("honey-oats-100", 640, 640, room(*H, bar("honey", 136, 528, 310) + oats(500, 560)), "Honey and Oats Soap, rectangular 100 g bar")
    save("honey-oats-30", 640, 640, room(*H, oval("honey", 320, 528, 270) + oats(490, 556)), "Honey and Oats Soap, oval 30 g bar")
    save("orange-cinnamon-box", 640, 640, room(*C, box("cinnamon", 212, 548, 204) + cinnamon(436, 556, 120, -8) + orange(170, 530, 40)), "Orange Cinnamon Soap box, 100 g")
    save("orange-cinnamon-100", 640, 640, room(*C, bar("cinnamon", 136, 528, 310) + orange(500, 530, 44)), "Orange Cinnamon Soap, rectangular 100 g bar")
    save("orange-cinnamon-30", 640, 640, room(*C, oval("cinnamon", 310, 528, 270) + cinnamon(440, 552, 120, -8)), "Orange Cinnamon Soap, oval 30 g bar")
    save("butter-honey", 640, 640, room(SAND, INNER, jar("honey", 320, 540, 290)), "Sample drawing of a honey body butter jar")
    save("butter-cinnamon", 640, 640, room(SAND, INNER, jar("cinnamon", 320, 540, 290)), "Sample drawing of a cinnamon body butter jar")
    save("butter-mango", 640, 640, room(SAND, INNER, jar("mango", 320, 540, 290)), "Sample drawing of a mango body butter jar")
    # no wall, for coloured backgrounds
    save("hero", 640, 710, aala(40, 10, 560, 700, SAND) + box("cinnamon", 350, 640, 186) + box("honey", 84, 640, 214)
         + oval("honey", 250, 706, 110) + bar("cinnamon", 340, 702, 112, band=False), "Honey and Oats and Orange Cinnamon soap boxes with bare soap bars in an arched niche")
    save("category-soaps", 640, 560, aala(70, 10, 500, 550, INNER) + bar("honey", 170, 366, 240) + bar("cinnamon", 190, 510, 240) + oval("honey", 490, 528, 110), "Soap bars in an arched niche")
    save("category-butters", 640, 560, aala(70, 10, 500, 550, "#D9BC94") + jar("cinnamon", 420, 480, 190) + jar("honey", 252, 520, 220), "Body butter jars in an arched niche")
    save("film-bars", 760, 380, bar("honey", 40, 366, 380) + oval("honey", 600, 366, 250), "")
    save("film-bars-cinnamon", 760, 380, bar("cinnamon", 40, 366, 380) + oval("cinnamon", 600, 366, 250), "")
