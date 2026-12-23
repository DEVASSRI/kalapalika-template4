"""Builds every page of the site, plus js/products.js, from the details below.

    python3 source/build.py      (run from the template4 folder)

Edit names, prices, pictures and words HERE, not in the .html files:
the .html files are overwritten each time this runs.
Contact details live in js/config.js and need no build."""
import hashlib, html, json, os, re
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")

# Header logo: the kit's horizontal lockup with a larger, bold "House of Kalapalika"
# (logo/kit/svg/deh-horizontal-bold-tagline-on-cream.svg, made by the kit's build_bold_tagline.py).
import shutil
shutil.copy2(f"{ROOT}/../logo/kit/svg/deh-horizontal-bold-tagline-on-cream.svg", f"{ROOT}/assets/brand/")
e = html.escape
NL = "\n"

def V(rel):
    """rel?v=<content hash>, so browsers fetch a file again as soon as it changes (GitHub Pages lets them keep old copies for 10 minutes)."""
    return f"{rel}?v={hashlib.md5(open(f'{ROOT}/{rel}', 'rb').read()).hexdigest()[:8]}"

# ------------------------------------------------------------------ products
SOAP_USE = ["Wet the bar and work it into a lather in your hands or on a soft cloth.",
            "Smooth over damp skin, then rinse well.",
            "Let the bar dry on a draining soap dish, away from standing water, so it lasts longer."]
PATCH = "Every skin is different. Try the bar on a small patch of skin first, and stop using it if your skin reacts."

PRODUCTS = {
    "honey-oats": dict(
        kind="soap", name="Honey & Oats Soap", url="honey-oats-soap.html", code="SCP-BHO0002", process="Cold pressed", cure_days=14,
        card="Raw honey and whole rolled oats, for dry and sensitive skin.",
        description="A handmade bar of raw honey, whole rolled oats, cold pressed olive oil and beeswax, made for dry and sensitive skin.",
        cover="honey-oats-scene", sizes=dict(full=("100", 210), trial=("30", 70)),
        ticks=["Made for dry and sensitive skin", "Cold pressed and cured for two weeks", "Natural ingredients, as in every Deh product"],
        ingredients=[("Cold pressed olive oil", "The base of the bar, chosen for a mild lather on dry skin."),
                     ("Raw honey", "Stirred into the oil for a soft, creamy feel."),
                     ("Whole rolled oats", "A gentle texture you can see in every bar."),
                     ("Beeswax", "Helps the bar stay firm, so it lasts longer in your soap dish.")],
        suits="Made for dry and sensitive skin.",
        facts=[("Process", "Cold pressed, made by hand"), ("Curing", "Two weeks")]),
    "orange-cinnamon": dict(
        kind="soap", name="Orange Cinnamon Soap", url="orange-cinnamon-soap.html", code="SCP-OCA0003", process="Cold pressed", cure_days=21,
        card="Orange and cinnamon, softened with mango butter.",
        description="A handmade bar of orange, cinnamon and mango butter, for a warm and bright start to the daily bath.",
        cover="orange-cinnamon-scene", photo="orange-cinnamon-scene", shape="Round", sizes=dict(full=("100", 210), trial=("30", 70)),
        ticks=["Orange, cinnamon and mango butter", "Cold pressed and cured for three weeks", "Natural ingredients, as in every Deh product"],
        ingredients=[("Orange", "The bright, fresh side of the bar."),
                     ("Cinnamon", "A warm spice that balances the orange."),
                     ("Mango butter", "A rich plant butter, chosen for a creamy feel.")],
        suits="Made for everyday bathing. Cinnamon and orange can be strong for very sensitive skin, so start with the 30g trial bar and a patch test. If your skin reacts easily, look at Honey & Oats first.",
        facts=[("Process", "Cold pressed, made by hand"), ("Curing", "Three weeks")]),
    "shea-peppermint": dict(
        kind="soap", name="Shea Butter Olive Oil Peppermint Soap", url="shea-butter-olive-oil-peppermint-soap.html", code="SCP-SOP0001", process="Cold pressed", cure_days=21,
        card="Shea butter and olive oil with peppermint, for dry skin and a fresh, cool feel.",
        description="A handmade bar of shea butter, olive oil and peppermint, made for dry skin, with a fresh, cool feel.",
        cover="shea-peppermint-scene", sizes=dict(full=("100", 210), trial=("30", 70)),
        ticks=["Made for dry skin, with a fresh, cool feel", "Cold pressed and cured for three weeks", "Natural ingredients, as in every Deh product"],
        ingredients=[("Shea butter", "A rich plant butter, chosen for dry skin."),
                     ("Olive oil", "A mild oil at the heart of the bar."),
                     ("Peppermint", "Gives the bar its fresh, cool feel.")],
        suits="Made for dry skin, and for anyone who likes a fresh, cool feel in the bath.",
        facts=[("Process", "Cold pressed, made by hand"), ("Curing", "Three weeks")]),
    "carrot-turmeric": dict(
        kind="soap", name="Carrot Turmeric Bergamot Soap", url="carrot-turmeric-bergamot-soap.html", code="SHP-CTB0004", process="Hot pressed", cure_days=21,
        card="Carrot, turmeric and bergamot, for all skin types, with a pleasant fragrance.",
        description="A handmade bar of carrot, turmeric and bergamot, for all skin types, with a pleasant fragrance.",
        cover="carrot-turmeric-scene", sizes=dict(full=("100", 250), trial=("30", 85)),
        ticks=["Made for all skin types", "Hot pressed and cured for three weeks", "Natural ingredients, as in every Deh product"],
        ingredients=[("Carrot", "A familiar kitchen ingredient, at the heart of this bar."),
                     ("Turmeric", "Long used in Indian skin care."),
                     ("Bergamot", "A citrus fruit that adds a bright, fresh note.")],
        suits="Made for all skin types.",
        facts=[("Process", "Hot pressed, made by hand"), ("Curing", "Three weeks")]),
    "rose-clove": dict(
        kind="soap", name="Rose Clove Soap", url="rose-clove-soap.html", code="SCP-RC0005", process="Cold pressed", cure_days=21,
        card="Rose and clove, for all skin types, with a fragrance that keeps you fresh for longer.",
        description="A handmade bar of rose and clove, for all skin types, with a fragrance that keeps you fresh for longer.",
        cover="rose-clove-scene", photo="rose-clove-scene", shape="Flower shaped", sizes=dict(full=("100", 250), trial=("30", 85)),
        ticks=["Made for all skin types", "Cold pressed and cured for three weeks", "A fragrance that keeps you fresh for longer"],
        ingredients=[("Rose", "For a soft floral fragrance."),
                     ("Clove", "A warm spice note that rounds out the rose.")],
        suits="Made for all skin types.",
        facts=[("Process", "Cold pressed, made by hand"), ("Curing", "Three weeks")]),
}

# SAMPLE products: names, prices and sizes are stand ins until the real range is ready.
BUTTERS = {
    "butter-honey": dict(name="Honey Body Butter", url="honey-body-butter.html", cover="butter-honey", price=450, size="100g jar", card="A rich butter with honey, for dry skin."),
    "butter-cinnamon": dict(name="Cinnamon Body Butter", url="cinnamon-body-butter.html", cover="butter-cinnamon", price=450, size="100g jar", card="A rich butter with warm cinnamon."),
    "butter-mango": dict(name="Mango Body Butter", url="mango-body-butter.html", cover="butter-mango", price=490, size="100g jar", card="A rich butter with mango."),
}
def PIC(name):
    """A real photo (.jpg, made by source/soap_photos.swift and source/scenes) if there is one, otherwise the drawing (.svg, made by source/artwork.py)."""
    return next(p for p in (f"assets/products/{name}.jpg", f"assets/products/{name}.svg") if os.path.exists(f"{ROOT}/{p}"))
SIZE = {"100": ("Full bar 100g", "Rectangular"), "30": ("Trial bar 30g", "Oval")}
# A product with real photos has photo= (one bar; "-group" shows several, "-box" the box) and shape= for its 100g bar.
SHAPE = lambda p, s: p["shape"] if s == "100" and "shape" in p else SIZE[s][1]
# Real photos replace every drawing of that soap, so both sizes use them, with a line saying which bar is pictured.
BAR = lambda k, p, s: p["photo"] if "photo" in p else f"{k}-{s}"
NOTE = lambda p: f'Pictured: the 100g bar. The 30g trial bar is {SIZE["30"][1].lower()}.' if "photo" in p else ""

def rupees(n): return f"₹{n:,}"
FULL = lambda p: p["sizes"]["full"][1]
TRIAL = lambda p: p["sizes"]["trial"][1]

# ------------------------------------------------------------------ data for the basket and quick view
shop = {k: dict(name=p["name"], code=p["code"], url=p["url"], description=p["description"], note=NOTE(p),
                sizes={s: dict(label=SIZE[s][0], shape=SHAPE(p, s), price=c, image=V(PIC(BAR(k, p, s)))) for s, c in sorted(p["sizes"].values(), key=lambda x: -int(x[0]))})
        for k, p in PRODUCTS.items()}
open(f"{ROOT}/js/products.js", "w").write("/* Built by source/build.py. Edit that file, not this one. */\nwindow.DEH_PRODUCTS = " + json.dumps(shop, indent=2, ensure_ascii=False) + ";\n")

# ------------------------------------------------------------------ shared pieces
NAV = [("Soaps", "index.html#soaps"), ("Body butters", "index.html#body-butters"), ("Why Deh ?", "index.html#why"), ("Reviews", "index.html#reviews")]

def page(file, title, desc, body, head="", current="", index=True):
    nav = lambda i="": "".join(f'<{"li" if i else "span"}{f""" style="--i:{n}" """ if i else ""}><a href="{u}"{" aria-current=true" if t == current else ""}>{t}</a></{"li" if i else "span"}>' for n, (t, u) in enumerate(NAV))
    out = f"""<!DOCTYPE html>
<!-- Built by source/build.py. Edit that file, not this one. -->
<html lang="en-IN">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <title>{e(title)}</title>
  <meta name="description" content="{e(desc)}">{'' if index else NL + '  <meta name="robots" content="noindex">'}
  <meta name="theme-color" content="#7E1A26">
  <meta name="color-scheme" content="only light">
  <meta property="og:type" content="website">
  <meta property="og:site_name" content="Deh, House of Kalapalika">
  <meta property="og:title" content="{e(title)}">
  <meta property="og:description" content="{e(desc)}">
  <meta property="og:image" content="assets/og-image.png">
  <meta name="twitter:card" content="summary_large_image">
  <link rel="icon" href="favicon.ico" sizes="48x48">
  <link rel="icon" href="favicon.svg" type="image/svg+xml">
  <link rel="apple-touch-icon" href="apple-touch-icon.png">
  <link rel="manifest" href="site.webmanifest">
  <link rel="preload" href="fonts/TiroDevanagariHindi-Regular.ttf" as="font" type="font/ttf" crossorigin>
  <link rel="stylesheet" href="https://unpkg.com/@phosphor-icons/web@2.1.1/src/regular/style.css">
  <link rel="stylesheet" href="{V("css/styles.css")}">{head}
</head>
<body>
  <a class="skip-link" href="#main">Skip to content</a>

  <header class="site-header">
    <div class="container">
      <a class="logo" href="index.html" aria-label="Deh, home"><img src="{V("assets/brand/deh-horizontal-bold-tagline-on-cream.svg")}" alt="Deh, House of Kalapalika" width="642" height="244"></a>
      <nav class="site-nav" aria-label="Main">{nav()}</nav>
      <button class="icon-btn bag-btn" type="button" data-open-bag aria-label="Open basket, 0 items"><i class="ph ph-shopping-bag" aria-hidden="true"></i><span class="bag-count" data-bag-count aria-hidden="true" hidden>0</span></button>
      <button class="icon-btn menu-btn" type="button" data-open-menu aria-label="Open menu"><i class="ph ph-list" aria-hidden="true"></i></button>
    </div>
  </header>

  <main id="main">
{body}
  </main>

  <footer class="site-footer on-red">
    <div class="container">
      <div class="footer-grid">
        <div><img src="assets/brand/deh-stacked-on-red.svg" alt="Deh, House of Kalapalika" width="250" height="370" loading="lazy"></div>
        <div><h2>Shop</h2><ul>
          {"".join(f'<li><a href="{p["url"]}">{e(p["name"])}</a></li>' for p in PRODUCTS.values())}
          <li><a href="index.html#body-butters">Body butters</a></li></ul></div>
        <div><h2>Help</h2><ul>
          <li><a href="honey-oats-soap.html#faq">Questions</a></li>
          <li><a href="terms.html#delivery">Delivery and returns</a></li>
          <li><a href="terms.html#damaged">Damaged orders</a></li>
          <li><a href="privacy.html">Privacy policy</a></li>
          <li><a href="terms.html">Terms and conditions</a></li></ul></div>
        <div><h2>Contact</h2><ul>
          <li><a data-wa="" href="https://wa.me/918297666451">WhatsApp +91 82976 66451</a></li>
          <li><a data-mail="" href="mailto:houseofkalapalika@gmail.com">houseofkalapalika@gmail.com</a></li>
          <li><a data-ig href="https://www.instagram.com/vayananjali/">Instagram @vayananjali</a></li></ul></div>
      </div>
      <div class="footer-end body-6"><p>© <span data-year>2026</span> House of Kalapalika</p><p>Deh is a brand by House of Kalapalika</p></div>
    </div>
  </footer>

  <dialog class="drawer menu-panel" id="menu" aria-label="Menu">
    <div class="dialog-head"><span class="title-1">Menu</span><button class="icon-btn" type="button" data-close aria-label="Close menu"><i class="ph ph-x" aria-hidden="true"></i></button></div>
    <ul>{nav("li")}</ul>
  </dialog>
  <dialog class="drawer" id="bag" aria-labelledby="bag-title">
    <div class="dialog-head"><h2 class="title-1" id="bag-title">Your basket</h2><button class="icon-btn" type="button" data-close aria-label="Close basket"><i class="ph ph-x" aria-hidden="true"></i></button></div>
    <div class="bag-body" data-bag-body></div>
    <div class="bag-foot" data-bag-foot hidden>
      <dl><div><dt>Delivery in 3 to 7 days</dt><dd>Free</dd></div><div class="title-1"><dt>Total</dt><dd class="price" data-total>₹0</dd></div></dl>
      <a class="btn btn-primary" data-checkout href="https://wa.me/918297666451">Order on WhatsApp</a>
      <p class="body-6">WhatsApp opens with your order written out. Press send, and we will confirm payment and delivery with you there.</p>
    </div>
  </dialog>
  <dialog class="quick" id="quick">
    <button class="icon-btn" type="button" data-close aria-label="Close quick view"><i class="ph ph-x" aria-hidden="true"></i></button>
    <div data-quick-body></div>
  </dialog>
  <div class="toast" data-toast role="status"><span data-toast-text></span><button class="link-btn" type="button" data-open-bag>View basket</button></div>

  <script src="{V("js/config.js")}"></script>
  <script src="{V("js/products.js")}"></script>
  <script src="{V("js/main.js")}"></script>
</body>
</html>
"""
    open(f"{ROOT}/{file}", "w").write(out)

def ld(data): return f'\n  <script type="application/ld+json">{json.dumps(data, ensure_ascii=False)}</script>'
def pic(name, alt="", lazy=True, w=640, h=640, extra=""): return f'<img {extra}src="{V(PIC(name))}" alt="{e(alt)}" width="{w}" height="{h}"{" loading=lazy" if lazy else ""}>'

def sizes(p, name):
    return f"""<fieldset class="sizes"><legend>Size</legend>{"".join(
        f'<label><input type="radio" name="{name}" value="{s}" data-size{" checked" if s == "100" else ""}><span>{SIZE[s][0]}</span><span class="body-6">{SHAPE(p, s)}, {rupees(c)}</span></label>' for s, c in p["sizes"].values())}</fieldset>"""

def soap_card(k, h="h3"):
    p = PRODUCTS[k]
    return f"""<article class="product">
            <a class="product-pic" href="{p["url"]}" tabindex="-1" aria-hidden="true">{pic(p["cover"])}</a>
            <{h} class="heading-5"><a href="{p["url"]}">{e(p["name"])}</a></{h}>
            <p class="body-6 code">Product code {p["code"]}</p>
            <p class="desc">{e(p["card"])}</p>
            <div class="foot">
              <p><span class="title-1 price">{rupees(FULL(p))}</span> for 100g, or {rupees(TRIAL(p))} for a 30g trial bar</p>
              <div class="actions">
                <button class="btn btn-primary" type="button" data-add="{k}/100" aria-label="Add {e(p["name"])} 100g to basket">Add to basket</button>
                <button class="btn" type="button" data-quick="{k}" aria-label="Quick view of {e(p["name"])}">Quick view</button>
              </div>
            </div>
          </article>"""

def butter_card(k):
    p = BUTTERS[k]
    return f"""<article class="product">
            <a class="product-pic" href="{p["url"]}" tabindex="-1" aria-hidden="true">{pic(p["cover"])}</a>
            <h3 class="title-1"><a href="{p["url"]}">{p["name"]}</a></h3>
            <p class="desc">{p["card"]}</p>
            <div class="foot"><p><span class="price">{rupees(p["price"])}</span> for a {p["size"]} <span class="mark">Sample details</span></p>
              <div class="actions"><a class="btn" href="{p["url"]}" aria-label="Coming soon, see {p["name"]}">Coming soon</a></div></div>
          </article>"""

def panel(title, inner, open_=False):
    return f'<details{" open" if open_ else ""}><summary class="title-2"><span>{title}</span><i class="ph ph-plus" aria-hidden="true"></i></summary><div class="in">{inner}</div></details>'
def facts(rows): return '<dl class="facts">' + "".join(f"<div><dt>{e(a)}</dt><dd>{e(b)}</dd></div>" for a, b in rows) + "</dl>"

VOICES = lambda who, k="honey-oats": f"""    <section class="section voices" id="reviews" aria-labelledby="reviews-title">
      <div class="container">
        <div>
          <h2 class="heading-3" id="reviews-title">Be among the first to tell us</h2>
          <p>Deh is new, so we have no customer reviews to show you yet, and we will not make them up. Use {who} for a few days, then tell us how it felt on your skin. With your permission, your words and photo will appear here.</p>
          <div class="actions">
            <a class="btn btn-primary" data-wa="Hello Deh, here is my review:" href="https://wa.me/918297666451">Share on WhatsApp</a>
            <a class="btn" href="{PRODUCTS[k]["url"]}?size=30">Start with a {rupees(TRIAL(PRODUCTS[k]))} trial bar</a>
          </div>
        </div>
        <img src="assets/brand/deh-round-sticker.svg" alt="" width="400" height="400" loading="lazy">
      </div>
    </section>"""
FINAL = lambda h, p, link, label: f"""    <section class="final on-red" aria-labelledby="final-title">
      <div>
        <h2 class="heading-2" id="final-title">{h}</h2>
        <p class="title-2">{p}</p>
        <a class="btn btn-gold" href="{link}">{label}</a>
      </div>
    </section>"""

# ------------------------------------------------------------------ landing page
def niche(inner):  # small aala holding one drawing
    return f'<svg viewBox="0 0 88 104" aria-hidden="true"><path fill="#7E1A26" d="M2 104V50C2 35 14 27 25 19C35 12 41 8 44 0C47 8 53 12 63 19C74 27 86 35 86 50V104Z"/>{inner}</svg>'
WHY = [
    (niche('<g fill="#D9B25C"><path d="M16 62h56c0 18-12 30-28 30S16 80 16 62Z"/><ellipse cx="44" cy="62" rx="28" ry="6" fill="#F7EFE2"/><ellipse cx="34" cy="45" rx="7" ry="3.5" transform="rotate(30 34 45)"/><ellipse cx="49" cy="36" rx="7" ry="3.5" transform="rotate(-40 49 36)"/><ellipse cx="56" cy="50" rx="7" ry="3.5" transform="rotate(15 56 50)"/></g>'),
     "Natural ingredients in every product", "Soaps today, body butters next. Each product page tells you what is inside and why we chose it."),
    (niche('<path fill="#F7EFE2" d="M14 62l12-8h48l-12 8z"/><path fill="#B98B5E" d="M62 62l12-8v24l-12 8z"/><path fill="#E4CD9D" d="M14 62h48v24H14z"/><path fill="#D9B25C" d="M30 62l12-8h16l-12 8v24H30z"/>'),
     "Made by hand, never rushed", "Every bar is made by hand at House of Kalapalika, then rests for two to three weeks before it reaches you."),
    (niche('<path fill="#B98B5E" d="M18 62v12a26 16 0 0 0 52 0V62z"/><ellipse cx="44" cy="62" rx="26" ry="16" fill="#E4CD9D"/><ellipse cx="44" cy="62" rx="21" ry="12" fill="none" stroke="#7E1A26" stroke-width="1.5"/><text x="44" y="67" text-anchor="middle" font-size="15" fill="#7E1A26">₹70</text>'),
     "Try it before the full bar", "Every soap comes as a 30g trial bar from ₹70, so you can see how your skin feels first."),
    (niche('<path fill="#D9B25C" d="M18 52h52v38H18z"/><path fill="#F7EFE2" d="M18 52l6-12h40l6 12z"/><path fill="#7E1A26" d="M41 40h6v50h-6z"/>'),
     "Free delivery, with help if it breaks", "Delivery is free across India in 3 to 7 days. If your order arrives damaged, tell us within 48 hours and we will put it right."),
]
HEADLINE = "Nature’s finest,<br> refined for everyday indulgence"
page("index.html", "Deh by House of Kalapalika | Handmade natural soaps and body care",
     "Five handmade soaps with natural ingredients, from Honey & Oats to Rose Clove. From ₹210 for 100g, or ₹70 for a trial bar. Free delivery across India.", f"""    <section class="hero on-red" aria-labelledby="hero-title">
      <div class="container hero-grid">
        <div class="hero-copy">
          <h1 class="heading-1" id="hero-title">{HEADLINE}</h1>
          <p class="title-1">Handmade body care with natural ingredients in every product, delivered free across India.</p>
          <a class="btn btn-gold" href="#shop">Shop now</a>
        </div>
        <div class="hero-cloth"><span class="arch-frame hero-in">{pic("hero-scene", "A Rose Clove soap on green silk with three Deh boxes, a cut orange, a rose, cinnamon and cloves", False, 1120, 1120, 'class="arched" fetchpriority="high" ')}</span></div>
      </div>
    </section>
    <div class="strip" aria-hidden="true"></div>

    <section aria-label="Categories" class="categories">
      <a class="category" href="#soaps"><h2 class="heading-3">Soaps</h2><p>Five handmade bars, each in two sizes</p><span class="go">See the soaps</span>{pic("orange-cinnamon-scene", w=1120, h=1120, extra='class="arched" ')}</a>
      <a class="category" href="#body-butters"><h2 class="heading-3" style="color:var(--red-deep)">Body butters</h2><p>Our next range, on its way</p><span class="go">See what is coming</span>{pic("category-butters", w=640, h=560)}</a>
    </section>

    <section class="section" id="shop" aria-label="Products">
      <div class="container">
        <div class="group" id="soaps">
          <div class="group-head"><h2 class="heading-3">Soaps</h2><p>Free delivery on every order</p></div>
          <div class="products three">
          {NL.join(soap_card(k) for k in PRODUCTS)}
          </div>
        </div>
        <div class="group" id="body-butters">
          <div class="group-head"><h2 class="heading-3">Body butters</h2><p>Coming soon, not on sale yet</p></div>
          <div class="products three">
          {NL.join(butter_card(k) for k in BUTTERS)}
          </div>
        </div>
      </div>
    </section>

    <section class="tagline" aria-label="Our promise"><div class="container">
      <p class="heading-2" data-tagline>Natural ingredients in every product we make. Honey, oats, orange, cinnamon, peppermint, turmeric, bergamot, rose. Things you already know by name.</p>
    </div></section>

    <section class="section" id="why" aria-labelledby="why-title">
      <div class="container why">
        <div class="section-head"><h2 class="heading-2" id="why-title">What makes us different</h2><p>Deh means body. We make what we would want to use on our own, and we tell you what goes into it.</p></div>
        <ul class="why-list">{"".join(f'<li>{s}<div><h3 class="title-1">{t}</h3><p>{d}</p></div></li>' for s, t, d in WHY)}</ul>
      </div>
    </section>

{VOICES("a bar")}

{FINAL("Your daily bath deserves better", "Five handmade soaps, with natural ingredients and free delivery across India.", "#shop", "Shop now")}""",
     head=ld({"@context": "https://schema.org", "@type": "Organization", "name": "Deh, House of Kalapalika", "email": "houseofkalapalika@gmail.com",
              "telephone": "+918297666451", "sameAs": ["https://www.instagram.com/vayananjali/"]}))

# ------------------------------------------------------------------ soap pages
CURE = """        <div class="story-card side-left" data-at="9" data-until="9.9"><h3 class="title-1">Cured for three weeks</h3><p>{proc}, then rested before it ships to you.</p><p class="body-6"><span data-cure-day="21">Day 0</span> of 21</p><div class="cure-meter" aria-hidden="true"><span data-cure-bar></span></div></div>"""
FILM_CARDS = {"honey-oats": """        <div class="story-card side-intro" data-at="0" data-until="0.6"><h2 class="heading-3" id="story-title">What goes into your bar</h2><p>Ingredients you can name, mixed by hand and cured for two weeks. Watch a Honey &amp; Oats bar come together.</p></div>
        <div class="story-card side-left" data-at="2" data-until="3"><h3 class="title-1">Cold pressed olive oil</h3><p>The base of every bar, chosen for a mild lather on dry skin.</p></div>
        <div class="story-card side-right" data-at="4" data-until="4.6"><h3 class="title-1">Raw honey</h3><p>Stirred into the oil for a soft, creamy feel on your skin.</p></div>
        <div class="story-card side-left" data-at="5" data-until="5.6"><h3 class="title-1">Whole rolled oats</h3><p>Gentle texture you can see in every bar.</p></div>
        <div class="story-card side-right" data-at="7" data-until="7.7"><h3 class="title-1">Beeswax</h3><p>Helps each bar stay firm, so it lasts longer in your soap dish.</p></div>
        <div class="story-card side-left" data-at="9" data-until="9.9"><h3 class="title-1">Cured for two weeks</h3><p>Cold pressed, then rested before it ships to you.</p><p class="body-6"><span data-cure-day="14">Day 0</span> of 14</p><div class="cure-meter" aria-hidden="true"><span data-cure-bar></span></div></div>""",
    "orange-cinnamon": """        <div class="story-card side-intro" data-at="0" data-until="0.6"><h2 class="heading-3" id="story-title">What goes into your bar</h2><p>Ingredients you can name, mixed by hand and cured for three weeks. Watch an Orange Cinnamon bar come together.</p></div>
        <div class="story-card side-left" data-at="2" data-until="3"><h3 class="title-1">Mango butter</h3><p>A rich plant butter, chosen for a creamy feel.</p></div>
        <div class="story-card side-right" data-at="4" data-until="4.6"><h3 class="title-1">Orange peel</h3><p>The bright, fresh side of the bar.</p></div>
        <div class="story-card side-left" data-at="5" data-until="5.6"><h3 class="title-1">Cinnamon</h3><p>A warm spice that balances the orange.</p></div>
        <div class="story-card side-right" data-at="7" data-until="7.7"><h3 class="title-1">Mixed by hand</h3><p>Every bar is made by hand at House of Kalapalika.</p></div>
""" + CURE.format(proc="Cold pressed"),
    "shea-peppermint": """        <div class="story-card side-intro" data-at="0" data-until="0.6"><h2 class="heading-3" id="story-title">What goes into your bar</h2><p>Ingredients you can name, mixed by hand and cured for three weeks. Watch a Shea Butter Olive Oil Peppermint bar come together.</p></div>
        <div class="story-card side-left" data-at="2" data-until="3"><h3 class="title-1">Olive oil</h3><p>A mild oil at the heart of the bar.</p></div>
        <div class="story-card side-right" data-at="4" data-until="4.6"><h3 class="title-1">Shea butter</h3><p>A rich plant butter, chosen for dry skin.</p></div>
        <div class="story-card side-left" data-at="5" data-until="5.6"><h3 class="title-1">Peppermint</h3><p>Gives the bar its fresh, cool feel.</p></div>
        <div class="story-card side-right" data-at="7" data-until="7.7"><h3 class="title-1">Mixed by hand</h3><p>Every bar is made by hand at House of Kalapalika.</p></div>
""" + CURE.format(proc="Cold pressed"),
    "carrot-turmeric": """        <div class="story-card side-intro" data-at="0" data-until="0.6"><h2 class="heading-3" id="story-title">What goes into your bar</h2><p>Ingredients you can name, mixed by hand and cured for three weeks. Watch a Carrot Turmeric Bergamot bar come together.</p></div>
        <div class="story-card side-left" data-at="2" data-until="3"><h3 class="title-1">Carrot</h3><p>A familiar kitchen ingredient, at the heart of this bar.</p></div>
        <div class="story-card side-right" data-at="4" data-until="4.6"><h3 class="title-1">Turmeric</h3><p>Long used in Indian skin care.</p></div>
        <div class="story-card side-left" data-at="5" data-until="5.6"><h3 class="title-1">Bergamot</h3><p>A citrus fruit that adds a bright, fresh note.</p></div>
        <div class="story-card side-right" data-at="7" data-until="7.7"><h3 class="title-1">Hot pressed, by hand</h3><p>The mix is heated while it is made, and stirred by hand.</p></div>
""" + CURE.format(proc="Hot pressed"),
    "rose-clove": """        <div class="story-card side-intro" data-at="0" data-until="0.6"><h2 class="heading-3" id="story-title">What goes into your bar</h2><p>Ingredients you can name, mixed by hand and cured for three weeks. Watch a Rose Clove bar come together.</p></div>
        <div class="story-card side-left" data-at="2" data-until="3"><h3 class="title-1">Rose</h3><p>For a soft floral fragrance.</p></div>
        <div class="story-card side-right" data-at="4" data-until="4.6"><h3 class="title-1">Clove</h3><p>A warm spice note that rounds out the rose.</p></div>
        <div class="story-card side-left" data-at="5" data-until="5.6"><h3 class="title-1">Fresh for longer</h3><p>A fragrance that keeps you fresh for longer.</p></div>
        <div class="story-card side-right" data-at="7" data-until="7.7"><h3 class="title-1">Mixed by hand</h3><p>Every bar is made by hand at House of Kalapalika.</p></div>
""" + CURE.format(proc="Cold pressed")}
def film(k):
    return f"""    <section class="story" id="story"{" data-frames" if k == "honey-oats" else ""} aria-labelledby="story-title">
      <div class="story-stage">
        <div class="strip" aria-hidden="true"></div>
        <div class="story-flood" aria-hidden="true"></div>
        {open(f"{ROOT}/source/film-{k}.html").read().strip()}
        <canvas class="story-canvas" aria-hidden="true"></canvas>
{FILM_CARDS[k]}
        <div class="story-card side-right story-finale" data-at="10.6" data-until="99" data-product="{k}"><h3 class="title-1">Your bar, ready to ship</h3>{sizes(PRODUCTS[k], "film-size")}<button class="btn btn-primary" type="button" data-add-chosen>Add to basket</button></div>
        <div class="story-controls" role="group" aria-label="Ingredients film">
          <button type="button" data-film-toggle aria-label="Play film"><i class="ph ph-play" aria-hidden="true"></i></button>
          <button type="button" data-film-replay aria-label="Play film from the start"><i class="ph ph-arrow-counter-clockwise" aria-hidden="true"></i></button>
        </div>
        <div class="story-progress" aria-hidden="true"></div>
      </div>
    </section>
"""
DAMAGE = 'Tell us within 48 hours with your order number and clear photos or a short video. We will arrange a replacement or refund once we have checked it. <a href="terms.html#damaged">Read the full policy</a>.'
CURE_Q = ("Why is the soap cured for three weeks?", "Cold pressed soap needs time to rest after it is poured. Curing lets each bar firm up before it ships to you.")
def faqs(p):
    own = {"honey-oats": [("Will it suit my sensitive skin?", "Every skin is different, so we suggest a patch test first. The 30g trial bar costs ₹70 and is an easy way to see how your skin responds before you buy the full bar."),
                          ("Why is the soap cured for two weeks?", "Cold pressed soap needs time to rest after it is poured. Curing lets each bar firm up before it ships to you.")],
           "orange-cinnamon": [("Will it suit my sensitive skin?", "Cinnamon and orange can be strong for very sensitive skin. Start with the 30g trial bar and a patch test, or choose Honey &amp; Oats, which we made for dry and sensitive skin."), CURE_Q],
           "shea-peppermint": [CURE_Q], "rose-clove": [CURE_Q],
           "carrot-turmeric": [("What does hot pressed mean?", "Hot pressed soap is heated while it is made. We still let every bar rest for three weeks so it firms up before it ships to you.")]}[p]
    return own + [
        ("How much does delivery cost, and how long does it take?", "Delivery is free anywhere in India and takes 3 to 7 days. The price you see is the price you pay."),
        ("Can I return a soap?", "Soap is a consumable product, so we do not accept returns."),
        ("What if my order arrives damaged?", DAMAGE),
        ("How do I pay?", "For now, orders are placed on WhatsApp, and we confirm payment with you there. Online payment is being set up."),
        ("How do I make my soap last longer?", "Keep the bar on a draining soap dish, away from standing water, so it can dry between uses.")]

# What the ingredients picture of a soap without real photos shows.
SHOWN = {"honey-oats": "honey, rolled oats and honeycomb on green silk", "shea-peppermint": "shea butter, shea nuts, olive oil, olives and peppermint on ivory silk",
         "carrot-turmeric": "carrots, turmeric and bergamot on green silk"}
def soap_page(k, title, desc):
    p = PRODUCTS[k]; keys = list(PRODUCTS); other = keys[(keys.index(k) + 1) % len(keys)]
    box, trial = ((p["photo"] if "photo" in p else k) + "-box", f'{p["name"]} box'), (f"{k}-30", f'{p["name"]}, Trial bar 30g')
    full = (BAR(k, p, "100"), f'{p["name"]}, Full bar 100g')
    shots = [full, (p["photo"] + "-group", f'{p["name"]}, several bars together'), box] if "photo" in p else [
        (p["cover"], f'{p["name"]} box with its ingredients'), (p["cover"] + "-ingredients", f'What goes into {p["name"]}: {SHOWN[k]}'), full, trial]
    qa = faqs(k)
    plain = lambda s: html.unescape(re.sub("<[^>]+>", "", s))
    tag = {"honey-oats": "Made by hand from honey, oats and olive oil. Gentle care for skin that reacts to almost everything.",
           "orange-cinnamon": "Orange to wake you, cinnamon to warm you. Mango butter to keep it soft.",
           "shea-peppermint": "Shea butter and olive oil for dry skin. Peppermint for a fresh, cool start.",
           "carrot-turmeric": "Carrot and turmeric from the Indian kitchen, lifted by bright bergamot. A bar for every skin.",
           "rose-clove": "Rose and clove, for a fragrance that stays with you."}[k]
    body = f"""    <div class="container">
      <nav class="crumbs body-6" aria-label="Breadcrumb"><ol><li><a href="index.html">Home</a></li><li><a href="index.html#soaps">Soaps</a></li><li aria-current="page">{e(p["name"])}</li></ol></nav>
      <section class="buy" data-product="{k}" aria-labelledby="product-title">
        <div class="gallery">
          {pic(shots[0][0], shots[0][1], False, extra='data-main-pic ')}
          <div class="thumbs" role="group" aria-label="Pictures">{"".join(f'<button type="button" data-pic="{V(PIC(s))}" data-alt="{e(a)}" aria-label="Show {e(a)}" aria-pressed="{"true" if i == 0 else "false"}">{pic(s, "", False)}</button>' for i, (s, a) in enumerate(shots))}</div>
          {f"""<p class="body-6 pictured">{NOTE(p)}</p>""" if NOTE(p) else ""}
        </div>
        <div class="buy-info">
          <h1 class="heading-2" id="product-title">{e(p["name"])}</h1>
          <p class="body-6 code">Product code {p["code"]}</p>
          <p class="title-2 lead">{e(p["description"])}</p>
          <p><span class="heading-5 price" data-price>{rupees(FULL(p))}</span> with free delivery</p>
          {sizes(p, "buy-size")}
          <div class="actions"><button class="btn btn-primary" type="button" data-add-chosen>Add to basket</button><button class="btn" type="button" data-buy-chosen>Buy now</button></div>
          <ul class="ticks">{"".join(f"<li>{e(t)}</li>" for t in p["ticks"])}</ul>
          <div class="panels">
            {panel("Ingredients, and why we chose them", facts(p["ingredients"]), True)}
            {panel("How to use", "".join(f"<p>{x}</p>" for x in SOAP_USE))}
            {panel("Who it suits", f'<p>{e(p["suits"])}</p><p>{PATCH}</p>')}
            {panel("Product details", facts([("Product code", p["code"]), ("Full bar", f"100g, {SHAPE(p, '100').lower()}, " + rupees(FULL(p))), ("Trial bar", "30g, oval, " + rupees(TRIAL(p)))] + p["facts"] + [("Made in", "India"), ("Made by", "House of Kalapalika")]))}
            {panel("Delivery and damaged orders", f"<p>Free delivery anywhere in India, in 3 to 7 days.</p><p>{DAMAGE}</p>")}
          </div>
        </div>
      </section>
    </div>

{film(k)}
    <section class="tagline" aria-label="Our promise"><div class="container"><p class="heading-2" data-tagline>{tag}</p></div></section>

    <section class="section" aria-labelledby="how-title">
      <div class="container">
        <div class="section-head"><h2 class="heading-3" id="how-title">From our hands to your soap dish</h2></div>
        <ol class="steps">
          <li><h3 class="title-1">Pick your size</h3><p>Start with the 30g trial bar if your skin is sensitive, or go straight to the full bar.</p></li>
          <li><h3 class="title-1">We pack it and ship it free</h3><p>Your order is wrapped with care and reaches you in 3 to 7 days.</p></li>
          <li><h3 class="title-1">Use it, then tell us</h3><p>Your review helps the next person choose with confidence.</p></li>
        </ol>
      </div>
    </section>

{VOICES("your bar", k)}

    <section class="section" id="faq" aria-labelledby="faq-title">
      <div class="container faq">
        <h2 class="heading-3" id="faq-title">Questions before you order</h2>
        <div class="panels">{"".join(panel(q, f"<p>{a}</p>") for q, a in qa)}</div>
      </div>
    </section>

    <section class="section" style="padding-top:0" aria-labelledby="more-title">
      <div class="container">
        <div class="group-head"><h2 class="heading-3" id="more-title">More from Deh</h2></div>
        <div class="products">{soap_card(other)}{butter_card({"honey-oats": "butter-honey", "orange-cinnamon": "butter-cinnamon"}.get(k, "butter-mango"))}</div>
      </div>
    </section>

{FINAL("Try one bar. Let your skin decide.", "Start with the 30g trial bar for " + rupees(TRIAL(p)) + ". Delivery across India is free.", "#main", "Choose your size")}"""
    head = ld({"@context": "https://schema.org", "@type": "Product", "name": p["name"], "description": p["description"], "brand": {"@type": "Brand", "name": "Deh"},
               "offers": [{"@type": "Offer", "name": SIZE[s][0], "price": str(c), "priceCurrency": "INR", "availability": "https://schema.org/InStock"} for s, c in p["sizes"].values()]})
    head += ld({"@context": "https://schema.org", "@type": "FAQPage", "mainEntity": [{"@type": "Question", "name": q, "acceptedAnswer": {"@type": "Answer", "text": plain(a)}} for q, a in qa]})
    page(p["url"], title, desc, body, head, "Soaps")

soap_page("honey-oats", "Honey & Oats Soap for dry, sensitive skin | Deh", "Handmade cold pressed soap with raw honey, rolled oats, olive oil and beeswax, cured for two weeks. ₹210 for 100g, ₹70 for a trial bar. Free delivery in India.")
soap_page("orange-cinnamon", "Orange Cinnamon Soap with mango butter | Deh", "Handmade soap with orange, cinnamon and mango butter, cured for three weeks. ₹210 for 100g, ₹70 for a trial bar. Free delivery across India.")
soap_page("shea-peppermint", "Shea Butter Olive Oil Peppermint Soap for dry skin | Deh", "Handmade cold pressed soap with shea butter, olive oil and peppermint, cured for three weeks. ₹210 for 100g, ₹70 for a trial bar. Free delivery in India.")
soap_page("carrot-turmeric", "Carrot Turmeric Bergamot Soap for all skin types | Deh", "Handmade hot pressed soap with carrot, turmeric and bergamot, cured for three weeks. ₹250 for 100g, ₹85 for a trial bar. Free delivery across India.")
soap_page("rose-clove", "Rose Clove Soap for long lasting freshness | Deh", "Handmade cold pressed soap with rose and clove, cured for three weeks. ₹250 for 100g, ₹85 for a trial bar. Free delivery across India.")

# ------------------------------------------------------------------ body butter pages (samples)
for k, p in BUTTERS.items():
    ask = f'Hello Deh, please tell me when {p["name"]} is ready.'
    page(p["url"], f'{p["name"]}, coming soon | Deh', f'{p["name"]} from Deh is coming soon. Ask us to tell you when it is ready.', f"""    <div class="container">
      <nav class="crumbs body-6" aria-label="Breadcrumb"><ol><li><a href="index.html">Home</a></li><li><a href="index.html#body-butters">Body butters</a></li><li aria-current="page">{p["name"]}</li></ol></nav>
      <section class="buy" aria-labelledby="product-title">
        <div class="gallery">{pic(p["cover"], p["name"] + " jar, sample drawing", False)}</div>
        <div class="buy-info">
          <h1 class="heading-2" id="product-title">{p["name"]}</h1>
          <p class="title-2 lead">{p["card"]} Made with natural ingredients, like everything from Deh.</p>
          <p><span class="heading-5 price">{rupees(p["price"])}</span> for a {p["size"]} <span class="mark">Sample details</span></p>
          <p>This body butter is not on sale yet. Its name, size and price may change before it arrives. Send us a message and we will tell you when it is ready.</p>
          <div class="actions"><a class="btn btn-primary" data-wa="{ask}" href="https://wa.me/918297666451">Tell me on WhatsApp</a><a class="btn" data-mail="{p["name"]}: tell me when it is ready" href="mailto:houseofkalapalika@gmail.com">Tell me by email</a></div>
        </div>
      </section>
    </div>
    <section class="section" style="padding-top:0" aria-labelledby="more-title">
      <div class="container">
        <div class="group-head"><h2 class="heading-3" id="more-title">Ready to order today</h2></div>
        <div class="products three">{"".join(soap_card(x) for x in PRODUCTS)}</div>
      </div>
    </section>""", current="Body butters", index=False)

# ------------------------------------------------------------------ terms, privacy, 404
ul = lambda *x: "<ul>" + "".join(f"<li>{i}</li>" for i in x) + "</ul>"
page("terms.html", "Terms, delivery and damaged orders | Deh", "Prices, free delivery, returns and our policy for damaged or defective products.", f"""    <div class="container prose">
      <h1 class="heading-2">Terms and conditions</h1>
      <h2>Prices</h2><p>All prices are in Indian rupees and include delivery. Honey &amp; Oats, Orange Cinnamon and Shea Butter Olive Oil Peppermint cost ₹210 for the 100g full bar and ₹70 for the 30g trial bar. Carrot Turmeric Bergamot and Rose Clove cost ₹250 for the 100g full bar and ₹85 for the 30g trial bar.</p>
      <h2 id="delivery">Delivery</h2><p>Delivery is free anywhere in India. Orders usually arrive in 3 to 7 days.</p>
      <h2>Returns</h2><p>Soap is a consumable product, so we do not accept returns. Damaged, defective and incorrect products are covered below.</p>
      <h2 id="damaged">Damaged or defective products</h2><p>We take great care in preparing, packaging and delivering our products. However, if your order arrives damaged or defective, we are happy to assist.</p>
      <h3>Reporting damage</h3>{ul("Please notify us within 48 hours of receiving your order.", "Share your order number along with clear photographs or a short video showing the damaged product and its packaging.", 'Contact us by <a data-mail="Damaged order" href="mailto:houseofkalapalika@gmail.com">email</a> or <a data-wa="Hello Deh, my order arrived damaged. My order number is " href="https://wa.me/918297666451">WhatsApp</a>.')}
      <h3>Eligible cases</h3><p>You may request a replacement or refund if:</p>{ul("The soap arrives broken or significantly damaged.", "The product is melted or deformed during transit.", "You receive an incorrect product.", "The product has a manufacturing defect.")}
      <h3>Resolution</h3><p>Once the damage is verified, we will arrange an appropriate resolution, which may include:</p>{ul("Replacement of the damaged product at no additional cost.", "Refund to the original payment method, where applicable.")}
      <h3>Important notes</h3>{ul("Please retain the original packaging until your complaint is resolved.", "Damaged products should not be used.", "Minor variations in colour, fragrance or appearance may occur due to the nature of handmade products and are not necessarily considered defects.", "Normal variations in handmade soaps do not qualify for replacement unless they affect product quality or usability.")}
      <h3>Our commitment</h3><p>Your satisfaction matters to us. Every concern will be reviewed fairly, and we will do our best to ensure a positive customer experience.</p>
      <h2>Using our soaps</h2><p>Our products are made with natural ingredients. {PATCH}</p>
    </div>""")
page("privacy.html", "Privacy policy | Deh", "What personal details Deh collects when you order, and how to reach us about them.", """    <div class="container prose">
      <h1 class="heading-2">Privacy policy</h1>
      <h2>Who we are</h2><p>Deh is a brand by House of Kalapalika and sells handmade body care in India. Contact us at <a data-mail="Privacy" href="mailto:houseofkalapalika@gmail.com">houseofkalapalika@gmail.com</a>.</p>
      <h2>What we collect</h2><p>When you order, we ask for the details needed to deliver it: your name, phone number and delivery address.</p>
      <h2>Your basket</h2><p>Your basket is saved in your own browser so it is still there when you come back. It is not sent to us until you send your order.</p>
      <h2>WhatsApp</h2><p>Orders are placed by sending us a WhatsApp message, so WhatsApp also handles that message under its own privacy policy.</p>
      <h2>Your rights</h2><p>You can ask us to show, correct or delete your personal details at any time by emailing us.</p>
    </div>""")
page("404.html", "Page not found | Deh", "This page could not be found.", f"""    <div class="container lost">
      {pic("honey-oats-30", "", False)}
      <h1 class="heading-3">This page slipped away</h1><p>The link may be old or mistyped. Your basket is still saved.</p>
      <a class="btn btn-primary" href="index.html">Back to the shop</a>
    </div>""", index=False)

print("Built", len([f for f in os.listdir(ROOT) if f.endswith(".html")]), "pages")
