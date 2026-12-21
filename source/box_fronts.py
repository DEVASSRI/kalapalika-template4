"""Draws the box fronts for the newer soaps into assets/brand/, in the same style as the kit's
Honey & Oats (red) and Orange Cinnamon (cream) box fronts. Reads the kit's logo shapes; never writes to the kit.
Needs: pip install fonttools uharfbuzz
Run: python3 source/box_fronts.py   (from the template4 folder)"""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.join(HERE, "..")
sys.path.insert(0, os.path.join(ROOT, "..", "logo", "kit", "source"))
from build_kit import LOCK, THEMES, canvas, tf, dump, new, bbox, pg, SY, GOLD, RED, CREAM
import uharfbuzz as hb
from fontTools.ttLib import TTFont
from fontTools.pens.svgPathPen import SVGPathPen
from fontTools.pens.transformPen import TransformPen

F = os.path.join(ROOT, "fonts/TiroDevanagariHindi-Regular.ttf")
gs = TTFont(F).getGlyphSet(); order = TTFont(F).getGlyphOrder(); hf = hb.Font(hb.Face(hb.Blob.from_file_path(F)))

def text(s, size, cx, y, col):
    b = hb.Buffer(); b.add_str(s); b.guess_segment_properties(); hb.shape(hf, b)
    k = size / hf.face.upem; x = cx - k * sum(p.x_advance for p in b.glyph_positions) / 2
    pen = SVGPathPen(gs, lambda v: f"{v:.2f}".rstrip("0").rstrip("."))
    for i, p in zip(b.glyph_infos, b.glyph_positions):
        gs[order[i.codepoint]].draw(TransformPen(pen, (k, 0, 0, -k, x + k * p.x_offset, y - k * p.y_offset))); x += k * p.x_advance
    return f'<path fill="{col}" d="{pen.getCommands()}"/>'

def logo(name, theme, h, cx, y):
    L, idx = LOCK[name]; L, w0, h0 = canvas(L, 2); k = h / h0
    return "".join(f'<path fill="{THEMES[theme][i]}" fill-rule="evenodd" d="{dump(tf(p, k, cx - w0 * k / 2, y))}"/>' for p, i in zip(L, idx))

cross = tf([s for s in new if 60 < bbox([s])[0] + 7 < 78 and bbox([s])[3] < 200 and bbox([s])[1] > 150], 1, -71.4, -SY)
X = lambda x, y, k=.8: f'<path fill="{GOLD}" fill-rule="evenodd" d="{dump(tf(cross, k, x, y))}"/>'
poly = lambda *q: f'<path fill="{GOLD}" d="{dump([pg(list(q))])}"/>'
def strip(n, x, y):
    o = "".join(X(x + 18 + 36 * i, y + 15, .785) for i in range(n))
    for i in range(n + 1):
        a, l, r = x + 36 * i, 4 * (i > 0), 4 * (i < n)
        o += poly((a - l, y), (a + r, y), (a, y + 5)) + poly((a - l, y + 30), (a, y + 25), (a + r, y + 30))
    return o

def save(name, w, h, body, title):
    open(f"{ROOT}/assets/brand/{name}.svg", "w").write(
        f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {w} {h}" width="{w}" height="{h}" role="img" aria-label="{title}"><title>{title}</title>{body}</svg>\n')

def red_box(lines, size=22):
    """330 x 470, like the Honey & Oats box. lines: one or two lines of the soap's name."""
    y0 = 385 if len(lines) == 1 else 368
    name = "".join(text(t, size, 165, y0 + i * 26, CREAM) for i, t in enumerate(lines))
    gy = y0 + (len(lines) - 1) * 26 + 26
    return (f'<rect width="330" height="470" fill="{RED}"/>' + strip(9, 3, 10) + logo("stacked", "on-red", 290 if len(lines) == 1 else 272, 165, 54)
            + name + text("100 g", 15, 165, gy, GOLD) + strip(9, 3, 430))

def cream_box(lines, size=20):
    """250 x 400, like the Orange Cinnamon box."""
    return (f'<rect width="250" height="400" fill="{CREAM}"/>' + logo("stacked", "on-cream", 250, 125, 34)
            + "".join(text(t, size, 125, 323 + i * 24, RED) for i, t in enumerate(lines)) + text("100 g", 15, 125, 347 + (len(lines) - 1) * 24, RED))

save("shea-peppermint-box-front", 330, 470, red_box(["Shea Butter Olive Oil", "Peppermint Soap"]), "Deh Shea Butter Olive Oil Peppermint Soap box front")
save("carrot-turmeric-box-front", 250, 400, cream_box(["Carrot Turmeric", "Bergamot Soap"]), "Deh Carrot Turmeric Bergamot Soap box front")
save("rose-clove-box-front", 330, 470, red_box(["Rose Clove Soap"]), "Deh Rose Clove Soap box front")
print("Box fronts written")
