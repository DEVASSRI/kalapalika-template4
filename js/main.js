/* Deh, House of Kalapalika: shop behaviour. Products come from js/products.js */
(() => {
  "use strict";

  const CONFIG = window.DEH_CONFIG;
  const PRODUCTS = window.DEH_PRODUCTS;
  const FRAMES = window.DEH_STORY_FRAMES || { enabled: false };
  const reduceMotion = window.matchMedia("(prefers-reduced-motion: reduce)").matches;
  const $ = (s, r = document) => r.querySelector(s);
  const $$ = (s, r = document) => Array.from(r.querySelectorAll(s));
  const clamp = (v, a = 0, b = 1) => Math.min(b, Math.max(a, v));
  const rupees = (n) => "₹" + n.toLocaleString("en-IN");
  const esc = (s) => s.replace(/&/g, "&amp;");

  /* A basket id is "product/size", for example "honey-oats/30" */
  const lookup = (id) => {
    const [key, size] = id.split("/");
    const p = PRODUCTS[key];
    return p && p.sizes[size] ? { ...p, ...p.sizes[size], title: p.name } : null;
  };

  /* ---------- Contact links ---------- */
  const waLink = (text) => `https://wa.me/${CONFIG.whatsappNumber}${text ? "?text=" + encodeURIComponent(text) : ""}`;
  const external = (a, href) => { a.href = href; a.target = "_blank"; a.rel = "noopener"; };
  $$("[data-wa]").forEach((a) => external(a, waLink(a.dataset.wa)));
  $$("[data-ig]").forEach((a) => external(a, CONFIG.instagramUrl));
  $$("[data-mail]").forEach((a) => { a.href = "mailto:" + CONFIG.email + (a.dataset.mail ? "?subject=" + encodeURIComponent(a.dataset.mail) : ""); });
  $$("[data-year]").forEach((el) => { el.textContent = new Date().getFullYear(); });

  /* ---------- Dialogs: a click on the backdrop or a close button shuts them ---------- */
  const menu = $("#menu"), bag = $("#bag"), quick = $("#quick");
  [menu, bag, quick].forEach((d) => d.addEventListener("click", (e) => {
    if (e.target === d || e.target.closest("[data-close]") || (d === menu && e.target.closest("a"))) d.close();
  }));
  const openOnly = (d) => {
    [menu, bag, quick].forEach((o) => { if (o !== d && o.open) o.close(); });
    if (!d.open) d.showModal();
  };

  /* ---------- Tagline: words colour in as they pass the trigger line ---------- */
  const tagline = $("[data-tagline]");
  if (tagline && !reduceMotion) {
    const text = tagline.textContent.trim();
    tagline.innerHTML = text.split(/\s+/).map((w) => `<span class="w">${esc(w)}</span>`).join(" ");
    const words = $$(".w", tagline);
    const io = new IntersectionObserver((entries) => entries.forEach((e) => {
      const i = words.indexOf(e.target);
      const on = e.isIntersecting || e.boundingClientRect.top < 0;
      // words on the same line follow each other
      e.target.style.transitionDelay = on ? (i % 8) * 60 + "ms" : "0ms";
      e.target.classList.toggle("on", on);
    }), { rootMargin: "0px 0px -35% 0px" });
    words.forEach((w) => io.observe(w));
  }

  /* ---------- Ingredients film (runs on a timer) ----------
     The drawings are source/film-<product>.html. Each layer says what it does:
       data-show="from to"           visible between these keyframes
       data-drip                     loops downwards
       data-fall="from to distance"  falls once
       data-stir="distance"          sways from side to side
       data-carried="from to distance"  hangs under the bee, then drops */
  const story = $("#story");
  if (story) {
    // keyframes: 0 intro, 1 bowl, 2 to 5 ingredients, 6 red wash, 7 and 8 mixing, 9 pouring, 10 finished bars, 11 end
    const LAST = 11;

    // Film timing: [seconds, keyframe]. Slow stretches give each card time to be read.
    // Move the seconds to change the pace; the last row sets the total length.
    const TIMELINE = [
      [0, 0], [3.5, 0.6], [5, 2], [8, 3], [9, 4], [11.8, 4.6], [12.6, 5],
      [15.2, 5.6], [16.8, 7], [19.6, 7.7], [21, 9], [24, 9.9], [26, LAST],
    ];
    const DURATION = TIMELINE[TIMELINE.length - 1][0];
    const keyframeAt = (s) => {
      const n = TIMELINE.findIndex(([end]) => end >= s);
      if (n <= 0) return n === 0 ? 0 : LAST;
      const [s0, k0] = TIMELINE[n - 1], [s1, k1] = TIMELINE[n];
      return k0 + (k1 - k0) * ((s - s0) / (s1 - s0));
    };
    const stage = $(".story-stage", story);
    const scene = $(".story-scene", story);
    const flood = $(".story-flood", story);
    const progressBar = $(".story-progress", story);
    const cards = $$(".story-card", story);
    const cureDay = $("[data-cure-day]", story);
    const cureBar = $("[data-cure-bar]", story);
    // fade in over `f` keyframes before `a`, fade out over `f` after `b`
    const vis = (k, a, b, f = 0.5) => Math.min(clamp((k - (a - f)) / f), clamp((b + f - k) / f));

    const nums = (s) => s.split(" ").map(Number);
    const layers = $$("[data-layer]", scene).map((el) => {
      const { show, fall, stir, carried } = el.dataset;
      return { el, show: nums(show), drip: "drip" in el.dataset, fall: fall && nums(fall), stir: Number(stir), carried: carried && nums(carried) };
    });
    // the bee's place at each keyframe, in scene units: it rests on the rim, fetches the beeswax, then hovers by the bars
    const BEE = [
      [1750, 140], [1010, 430], [1010, 430], [1010, 430], [1010, 420], [1040, 420],
      [1010, 430], [800, 250], [930, 420], [1150, 500], [1040, 440], [970, 420],
    ];
    const bee = $('[data-layer="bee"]', scene), wings = $(".bee-wings", scene); // Honey & Oats only

    const isMobile = () => window.innerWidth < 768;
    let lastMobile = null;
    const fitScene = () => {
      const m = isMobile();
      if (m === lastMobile) return;
      lastMobile = m;
      scene.setAttribute("viewBox", m ? "380 60 840 800" : "0 0 1600 900");
    };

    let time = reduceMotion ? DURATION : 0; // seconds into the film

    /* Optional real frame sequence */
    let frames = null;
    const canvas = $(".story-canvas", story);
    const ctx = canvas.getContext("2d");
    if (FRAMES.enabled && "frames" in story.dataset && !reduceMotion) {
      story.classList.add("has-frames");
      canvas.classList.add("is-loading");
      const set = isMobile() ? FRAMES.mobile : FRAMES.desktop;
      frames = new Array(set.count);
      let loaded = 0;
      const load = (i) => new Promise((res) => {
        const img = new Image();
        img.decoding = "async";
        img.onload = () => { frames[i] = img; loaded++; if (loaded === 1) { canvas.classList.remove("is-loading"); } render(); res(); };
        img.onerror = res;
        img.src = `${set.path}${String(i + 1).padStart(set.digits, "0")}.${set.ext}`;
      });
      // load in order, six at a time
      (async () => {
        for (let i = 0; i < set.count; i += 6) {
          await Promise.all(Array.from({ length: Math.min(6, set.count - i) }, (_, j) => load(i + j)));
        }
      })();
    }
    const drawFrame = (p) => {
      if (!frames) return;
      const dpr = Math.min(window.devicePixelRatio || 1, 2);
      const w = stage.clientWidth, h = stage.clientHeight;
      if (canvas.width !== w * dpr || canvas.height !== h * dpr) { canvas.width = w * dpr; canvas.height = h * dpr; }
      let i = Math.round(p * (frames.length - 1));
      // fall back to the nearest frame that has loaded
      let img = frames[i];
      for (let d = 1; !img && d < frames.length; d++) img = frames[i - d] || frames[i + d];
      if (!img) return;
      const s = Math.max(canvas.width / img.width, canvas.height / img.height);
      const dw = img.width * s, dh = img.height * s;
      ctx.drawImage(img, (canvas.width - dw) / 2, (canvas.height - dh) / 2, dw, dh);
    };

    const render = () => {
      fitScene();
      const k = keyframeAt(time);
      const p = k / LAST;
      progressBar.style.transform = `scaleX(${time / DURATION})`;

      if (frames) {
        drawFrame(p);
      } else {
        layers.forEach(({ el, show: [a, b] }) => { el.style.opacity = vis(k, a, b); });
        // red wash comes down behind the bowl, then lifts away
        const down = clamp((k - 5.2) / 0.8);
        const up = clamp((k - 9.4) / 0.6);
        flood.style.transform = `translateY(${(-101 + down * 101 - up * 101).toFixed(2)}%)`;

        // the bee flies between its places
        let x = 0, y = 0;
        if (bee) {
          const i = Math.min(Math.floor(k), LAST - 1), e = 1 - Math.pow(1 - (k - i), 3);
          [x, y] = [0, 1].map((n) => BEE[i][n] + (BEE[i + 1][n] - BEE[i][n]) * e);
          bee.setAttribute("transform", `translate(${x.toFixed(1)} ${(y + Math.sin(time * 3) * 8).toFixed(1)})`);
          if (!reduceMotion) wings.setAttribute("transform", `scale(1 ${(0.75 + 0.25 * Math.abs(Math.sin(time * 22))).toFixed(3)})`);
        }

        if (!reduceMotion) layers.forEach(({ el, drip, fall, stir, carried }) => {
          const move = (dx, dy) => el.setAttribute("transform", `translate(${dx.toFixed(1)} ${dy.toFixed(1)})`);
          if (drip) move(0, (k * 140) % 60);
          else if (fall) move(0, clamp((k - fall[0]) / (fall[1] - fall[0])) * fall[2]);
          else if (stir) move(Math.sin(time * 3) * stir, 0);
          else if (carried) {
            const [from, to, drop] = carried;
            // [800, 250] is where the bee hovers over the bowl
            if (k < from) move(x - 800, y - 250);
            else move(0, Math.pow(clamp((k - from) / (to - from)), 2) * drop);
          }
        });
      }

      // overlay cards (reduced motion lists them all, so leave them alone)
      if (!reduceMotion) cards.forEach((c) => {
        const o = vis(k, +c.dataset.at, +c.dataset.until, 0.4);
        c.style.opacity = o;
        const shift = (1 - o) * 24;
        const base = c.classList.contains("side-intro") ? "" :
          (window.innerWidth < 900 ? "translateX(-50%) " : "translateY(-50%) ");
        c.style.transform = `${base}translateY(${shift}px)`;
        c.classList.toggle("is-active", o > 0.6);
        // only the last card has controls; the rest stay readable to screen readers
        if (c.classList.contains("story-finale")) c.toggleAttribute("inert", o <= 0.6);
      });

      // curing counter
      if (!cureDay) return;
      const cure = clamp((k - 8.6) / 1.2);
      cureDay.textContent = "Day " + Math.round(cure * (+cureDay.dataset.cureDay || 14));
      cureBar.style.transform = `scaleX(${cure})`;
    };

    /* Playback: starts in view, pauses out of view, stops on the finished bar */
    const toggleBtn = $("[data-film-toggle]", story);
    const replayBtn = $("[data-film-replay]", story);
    let inView = false, userPaused = false, raf = 0, last = 0;

    const updateControls = () => {
      const ended = time >= DURATION;
      const [icon, label] = ended ? ["arrow-counter-clockwise", "Play film again"]
        : userPaused ? ["play", "Play film"] : ["pause", "Pause film"];
      toggleBtn.setAttribute("aria-label", label);
      toggleBtn.firstElementChild.className = "ph ph-" + icon;
      if (ended && document.activeElement === replayBtn) toggleBtn.focus({ preventScroll: true });
      replayBtn.hidden = ended;
    };
    const step = (now) => {
      time = Math.min(DURATION, time + Math.min((now - last) / 1000, 0.5));
      last = now;
      render();
      if (time < DURATION) raf = requestAnimationFrame(step);
      else { raf = 0; updateControls(); }
    };
    const sync = () => {
      const run = inView && !userPaused && time < DURATION;
      if (run && !raf) { last = performance.now(); raf = requestAnimationFrame(step); }
      if (!run && raf) { cancelAnimationFrame(raf); raf = 0; }
      updateControls();
    };
    const restart = () => { time = 0; userPaused = false; render(); sync(); };

    render();
    window.addEventListener("resize", render);
    if (reduceMotion) {
      story.classList.add("is-static");
    } else {
      toggleBtn.addEventListener("click", () => {
        if (time >= DURATION) return restart();
        userPaused = !userPaused;
        sync();
      });
      replayBtn.addEventListener("click", restart);
      new IntersectionObserver(([e]) => { inView = e.intersectionRatio >= 0.5; sync(); }, { threshold: [0, 0.5] }).observe(story);
    }
  }

  /* ---------- Size pickers and gallery ---------- */
  const sizeOf = (box) => { const r = $("[data-size]:checked", box); return r ? r.value : null; };
  const showPicture = (box, src, alt) => {
    const img = $("[data-main-pic]", box);
    if (!img) return;
    img.src = src; img.alt = alt;
    $$("[data-pic]", box).forEach((b) => b.setAttribute("aria-pressed", String(b.dataset.pic === src)));
  };
  document.addEventListener("change", (e) => {
    if (!e.target.matches("[data-size]")) return;
    const box = e.target.closest("[data-product]");
    const item = lookup(box.dataset.product + "/" + e.target.value);
    $$("[data-price]", box).forEach((el) => { el.textContent = rupees(item.price); });
    showPicture(box, item.image, `${item.title}, ${item.label}`);
  });
  // links such as honey-oats-soap.html?size=30 arrive with that size chosen
  const wanted = new URLSearchParams(location.search).get("size");
  if (wanted) {
    const radio = $$(".buy [data-size]").find((r) => r.value === wanted);
    if (radio) { radio.checked = true; radio.dispatchEvent(new Event("change", { bubbles: true })); }
  }

  /* ---------- Basket ---------- */
  const KEY = "deh-basket";
  let basket = {};
  try { basket = JSON.parse(localStorage.getItem(KEY)) || {}; } catch (_) { basket = {}; }
  Object.keys(basket).forEach((id) => { if (!lookup(id) || !(basket[id] > 0)) delete basket[id]; });

  const bagBody = $("[data-bag-body]"), bagFoot = $("[data-bag-foot]");
  const total = () => Object.entries(basket).reduce((s, [id, q]) => s + lookup(id).price * q, 0);

  const orderText = () => {
    const lines = Object.entries(basket).map(([id, q]) => { const i = lookup(id); return `${q} x ${i.title} [${i.code}], ${i.label} (${rupees(i.price * q)})`; });
    return `Hello Deh, I would like to order:\n${lines.join("\n")}\nTotal: ${rupees(total())}, free delivery`;
  };

  const renderBag = () => {
    const n = Object.values(basket).reduce((a, b) => a + b, 0);
    $$("[data-bag-count]").forEach((el) => { el.textContent = n; el.hidden = n === 0; });
    $("[data-open-bag]").setAttribute("aria-label", `Open basket, ${n} item${n === 1 ? "" : "s"}`);
    bagFoot.hidden = n === 0;
    if (n === 0) {
      bagBody.innerHTML = `<div class="bag-empty">
          <img src="assets/products/honey-oats-30.svg" alt="" width="640" height="640">
          <h3 class="title-1">Your basket is empty</h3>
          <p>New to Deh? The 30g Honey &amp; Oats trial bar is ₹70 and ships free.</p>
          <button class="btn btn-primary" type="button" data-add="honey-oats/30">Add the trial bar</button>
        </div>`;
      return;
    }
    bagBody.innerHTML = `<ul>${Object.entries(basket).map(([id, q]) => {
      const i = lookup(id), name = esc(`${i.title}, ${i.label}`);
      return `<li class="bag-item">
          <img src="${i.image}" alt="" width="640" height="640">
          <div>
            <h3 class="title-2">${esc(i.title)}</h3>
            <p class="caption-2">${i.label}, ${rupees(i.price)}</p>
            <p class="caption-2 code">Product code ${i.code}</p>
            <div class="qty">
              <button class="icon-btn" type="button" data-step="-1" data-id="${id}" aria-label="One less ${name}"><i class="ph ph-minus" aria-hidden="true"></i></button>
              <output aria-label="Quantity">${q}</output>
              <button class="icon-btn" type="button" data-step="1" data-id="${id}" aria-label="One more ${name}"><i class="ph ph-plus" aria-hidden="true"></i></button>
            </div>
          </div>
          <div style="text-align:right">
            <p class="price">${rupees(i.price * q)}</p>
            <button class="link-btn body-6" type="button" data-remove="${id}" aria-label="Remove ${name}">Remove</button>
          </div>
        </li>`;
    }).join("")}</ul>`;
    $("[data-total]").textContent = rupees(total());
    if (!CONFIG.checkoutEnabled) external($("[data-checkout]"), waLink(orderText()));
  };

  const setQty = (id, q) => {
    if (q > 0) basket[id] = q; else delete basket[id];
    try { localStorage.setItem(KEY, JSON.stringify(basket)); } catch (_) { /* private mode: basket lasts for this page */ }
    renderBag();
  };

  const toast = $("[data-toast]");
  let toastTimer;
  const add = (id) => {
    const i = lookup(id);
    if (!i) return;
    setQty(id, (basket[id] || 0) + 1);
    if (bag.open) return;
    if (quick.open) quick.close();
    $("[data-toast-text]").textContent = `${i.title}, ${i.label} added to your basket`;
    toast.classList.add("show");
    clearTimeout(toastTimer);
    toastTimer = setTimeout(() => toast.classList.remove("show"), 5000);
  };

  /* Connect your payment provider here, then set checkoutEnabled in config.js.
     Until then the checkout button opens WhatsApp with the order written out. */
  function startCheckout() {
    // TODO: create the order from `basket` with your provider and redirect to it.
  }

  /* ---------- Quick view ---------- */
  const openQuick = (key) => {
    const p = PRODUCTS[key];
    const sizes = Object.entries(p.sizes).sort(([a], [b]) => b - a); // full bar first
    const [first, firstItem] = sizes[0];
    quick.setAttribute("aria-label", p.name);
    $("[data-quick-body]").innerHTML = `<div class="quick-grid" data-product="${key}">
        <img data-main-pic src="${firstItem.image}" alt="${esc(p.name)}, ${firstItem.label}" width="640" height="640">
        <div>
          <h2 class="heading-5">${esc(p.name)}</h2>
          <p class="body-6 code">Product code ${p.code}</p>
          <p>${esc(p.description)}</p>
          <p class="title-1 price" data-price>${rupees(firstItem.price)}</p>
          <fieldset class="sizes"><legend>Size</legend>${sizes.map(([s, i]) => `
            <label><input type="radio" name="quick-size" value="${s}" data-size${s === first ? " checked" : ""}><span>${i.label}</span><span class="body-6">${i.shape}, ${rupees(i.price)}</span></label>`).join("")}
          </fieldset>
          ${p.note ? `<p class="body-6">${esc(p.note)}</p>` : ""}
          <div class="actions">
            <button class="btn btn-primary" type="button" data-add-chosen>Add to basket</button>
            <button class="btn" type="button" data-buy-chosen>Buy now</button>
          </div>
          <p><a href="${p.url}">See ingredients and full details</a></p>
        </div>
      </div>`;
    openOnly(quick);
  };

  /* ---------- Clicks ---------- */
  document.addEventListener("click", (e) => {
    const t = e.target.closest("button, a");
    if (!t) return;
    const d = t.dataset;
    const chosen = () => { const box = t.closest("[data-product]"); return box.dataset.product + "/" + sizeOf(box); };
    if ("openBag" in d) { toast.classList.remove("show"); openOnly(bag); }
    else if ("openMenu" in d) openOnly(menu);
    else if (d.quick) openQuick(d.quick);
    else if (d.pic) showPicture(t.closest("[data-product]"), d.pic, d.alt);
    else if (d.add) add(d.add);
    else if ("addChosen" in d) add(chosen());
    else if ("buyChosen" in d) { const id = chosen(); if (!basket[id]) setQty(id, 1); openOnly(bag); }
    else if (d.step) {
      const { id, step } = d;
      setQty(id, (basket[id] || 0) + Number(step));
      const again = $(`[data-id="${id}"][data-step="${step}"]`, bag) || $("[data-close]", bag);
      again.focus();
    }
    else if (d.remove) { setQty(d.remove, 0); $("[data-close]", bag).focus(); }
    else if ("checkout" in d && CONFIG.checkoutEnabled) { e.preventDefault(); startCheckout(); }
  });

  renderBag();
})();
