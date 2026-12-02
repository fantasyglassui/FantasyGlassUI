// The theme gallery: Copy the code puts a card's code on the clipboard (or selects it, where the browser won't).
(function () {
  var FG = window.FG;
  document.querySelectorAll("[data-copy]").forEach(function (b) {
    b.addEventListener("click", function () {
      var field = document.getElementById(b.getAttribute("data-copy"));
      FG.copy(field.value, function (ok) {
        if (!ok) { field.focus(); field.select(); }
        b.textContent = ok ? FG.L("Copied") : FG.L("Select the code and copy it");
        setTimeout(function () { b.textContent = FG.L("Copy the code"); }, 2000);
      });
    });
  });
})();

// (14.0) The family chips: only that family's cards stay, and the count says how many.
(function () {
  var FG = window.FG, row = document.getElementById("gal-fam"), count = document.getElementById("gal-count");
  if (!row || !count) return;
  var cards = document.querySelectorAll("#gal-grid .gal"), fam = "All";
  function draw() {
    var shown = 0;
    cards.forEach(function (c) { var on = fam === "All" || c.getAttribute("data-f") === fam; c.hidden = !on; if (on) shown++; });
    row.querySelectorAll("[data-f]").forEach(function (b) { b.setAttribute("aria-pressed", String(b.getAttribute("data-f") === fam)); });
    count.textContent = shown < cards.length ? FG.F("%d of %d themes", shown, cards.length) : FG.F("%d themes", cards.length);
  }
  row.addEventListener("click", function (ev) { var b = ev.target.closest("[data-f]"); if (!b) return; fam = b.getAttribute("data-f"); draw(); });
  FG.ready(draw);
})();

// (14.0) The theme of the month: the build shows its own month's; the reader's own month is shown instead when it differs.
(function () {
  var FG = window.FG, all = document.querySelectorAll(".tom");
  if (!all.length) return;
  var m = ("0" + (new Date().getMonth() + 1)).slice(-2), mine = document.querySelector('.tom[data-m="' + m + '"]');
  if (mine) all.forEach(function (a) { a.hidden = a !== mine; });
  document.querySelectorAll("[data-wear]").forEach(function (b) {
    b.addEventListener("click", function () { try { FG.wear(JSON.parse(b.getAttribute("data-wear"))); } catch (e) {} });
  });
})();

// (14.0) Starcut off and on: the "on" picture is shown from the slider's place to the right.
(function () {
  var s = document.getElementById("ba-slide"), on = document.getElementById("ba-on");
  if (!s || !on) return;
  function draw() { on.style.clipPath = "inset(0 0 0 " + s.value + "%)"; }
  s.addEventListener("input", draw); draw();
})();

// (14.0) An image card of a theme (theme idea 187): drawn on a canvas from the theme's colors, saved as a PNG.
// Nothing leaves the browser. The add-on's own themes come from FG_THEMES (data.js), the players' from the section.
(function () {
  var FG = window.FG, sel = document.getElementById("card-theme"), cv = document.getElementById("card-canvas");
  var sec = document.getElementById("card"), save = document.getElementById("card-save");
  if (!sel || !cv || !cv.getContext) return;
  var gal = [];
  try { gal = JSON.parse(sec.getAttribute("data-gallery")) || []; } catch (e) {}
  var THEMES = window.FG_THEMES || [];
  function pick(v) {
    if (v.indexOf("g:") === 0) return gal[+v.slice(2)];
    var n = v.slice(2);
    for (var i = 0; i < THEMES.length; i++) if (THEMES[i].n === n && THEMES[i].bg) return THEMES[i];
    return null;
  }
  function rgba(hex, a) { var n = parseInt(hex.slice(1), 16); return "rgba(" + (n >> 16) + "," + ((n >> 8) & 255) + "," + (n & 255) + "," + a + ")"; }
  function cutPath(c, x, y, w, h, k, fam) {   // the family's Starcut corner: a straight cut, with a step for Fantasy
    c.beginPath();
    if (fam === "Fantasy") {
      var s = k / 2;
      c.moveTo(x + k, y); c.lineTo(x + w - k, y); c.lineTo(x + w - k, y + s); c.lineTo(x + w - s, y + s); c.lineTo(x + w - s, y + k); c.lineTo(x + w, y + k);
      c.lineTo(x + w, y + h - k); c.lineTo(x + w - s, y + h - k); c.lineTo(x + w - s, y + h - s); c.lineTo(x + w - k, y + h - s); c.lineTo(x + w - k, y + h);
      c.lineTo(x + k, y + h); c.lineTo(x + k, y + h - s); c.lineTo(x + s, y + h - s); c.lineTo(x + s, y + h - k); c.lineTo(x, y + h - k);
      c.lineTo(x, y + k); c.lineTo(x + s, y + k); c.lineTo(x + s, y + s); c.lineTo(x + k, y + s); c.closePath();
    } else {
      c.moveTo(x + k, y); c.lineTo(x + w - k, y); c.lineTo(x + w, y + k); c.lineTo(x + w, y + h - k);
      c.lineTo(x + w - k, y + h); c.lineTo(x + k, y + h); c.lineTo(x, y + h - k); c.lineTo(x, y + k); c.closePath();
    }
  }
  function diamond(c, cx, cy, r, fill, line) {
    c.beginPath(); c.moveTo(cx, cy - r); c.lineTo(cx + r, cy); c.lineTo(cx, cy + r); c.lineTo(cx - r, cy); c.closePath();
    c.fillStyle = fill; c.fill(); c.lineWidth = 3; c.strokeStyle = line; c.stroke();
  }
  function draw(t) {
    var c = cv.getContext("2d"), W = cv.width, H = cv.height, tx = t.tx || "#eef0f6";
    var disp = "'Marcellus FG', Georgia, serif", body = "'Source Sans 3', system-ui, sans-serif";
    c.clearRect(0, 0, W, H);
    c.fillStyle = "#0d0f14"; c.fillRect(0, 0, W, H);
    // the panel: the family's look on the theme's own colors
    cutPath(c, 24, 24, W - 48, H - 48, 34, t.f);
    c.save(); c.clip();
    c.fillStyle = t.bg; c.fillRect(0, 0, W, H);
    if (t.f === "Glass") {
      var g = c.createLinearGradient(0, 0, 0, H); g.addColorStop(0, rgba("#ffffff", 0.14)); g.addColorStop(0.35, rgba("#ffffff", 0.02)); g.addColorStop(1, rgba("#000000", 0.25));
      c.fillStyle = g; c.fillRect(0, 0, W, H);
    } else if (t.f === "Celestial") {
      var h = c.createLinearGradient(0, H, 0, 0); h.addColorStop(0, rgba(t.ac, 0.22)); h.addColorStop(0.5, rgba(t.ac, 0)); c.fillStyle = h; c.fillRect(0, 0, W, H);
      var seed = 7; function rnd() { seed = (seed * 9301 + 49297) % 233280; return seed / 233280; }
      for (var i = 0; i < 140; i++) { c.fillStyle = rgba(i % 9 ? tx : t.ac, 0.25 + rnd() * 0.6); var r = rnd() < 0.9 ? 1.2 : 2.4; c.beginPath(); c.arc(rnd() * W, rnd() * H, r, 0, 7); c.fill(); }
    } else {
      c.strokeStyle = rgba("#ffffff", 0.025); c.lineWidth = 2;
      for (var x = -H; x < W; x += 6) { c.beginPath(); c.moveTo(x, 0); c.lineTo(x + H, H); c.stroke(); }
    }
    c.restore();
    cutPath(c, 24, 24, W - 48, H - 48, 34, t.f); c.lineWidth = 4; c.strokeStyle = t.bd; c.stroke();
    cutPath(c, 36, 36, W - 72, H - 72, 26, t.f); c.lineWidth = 1.5; c.strokeStyle = rgba(t.ac, 0.45); c.stroke();
    // the theme's name, family and words
    diamond(c, 118, 132, 40, rgba(t.ac, 0.25), t.bd);
    diamond(c, 118, 132, 18, t.ac, t.ac);
    c.textBaseline = "alphabetic"; c.fillStyle = t.ac; c.font = "64px " + disp;
    var name = t.n; c.fillText(name, 186, 156, W - 240);
    c.fillStyle = tx; c.font = "600 30px " + body;
    var d = t.d ? FG.L(t.d) : "";
    c.fillText(FG.L(t.f) + (d ? " · " + d : ""), 186, 204, W - 240);
    // the three colors
    var roles = [[FG.L("Panel"), t.bg], [FG.L("Rim"), t.bd], [FG.L("Accent"), t.ac]];
    roles.forEach(function (r, i) {
      var x = 96 + i * 340, y = 292;
      cutPath(c, x, y, 120, 120, 14, t.f); c.fillStyle = r[1]; c.fill(); c.lineWidth = 3; c.strokeStyle = rgba(tx, 0.7); c.stroke();
      c.fillStyle = tx; c.font = "600 30px " + body; c.fillText(r[0], x + 140, y + 52, 180);
      c.font = "26px 'JetBrains Mono', ui-monospace, monospace"; c.fillStyle = rgba(tx, 0.8); c.fillText(r[1].toUpperCase(), x + 140, y + 94);
    });
    // where it comes from
    c.fillStyle = rgba(tx, 0.85); c.font = "600 26px " + body; c.fillText("Fantasy Glass UI", 96, 540);
    c.font = "24px " + body; c.fillStyle = rgba(tx, 0.7);
    c.textAlign = "right"; c.fillText("fantasyglassui.com", W - 96, 540); c.textAlign = "left";
    c.fillStyle = t.ac; c.fillRect(96, 556, 220, 5);
  }
  function current() { var t = pick(sel.value); if (t) draw(t); return t; }
  function redraw() {
    current();
    if (document.fonts && document.fonts.load) Promise.all([document.fonts.load("64px 'Marcellus FG'"), document.fonts.load("600 30px 'Source Sans 3'")]).then(current, function () {});
  }
  sel.addEventListener("change", redraw);
  document.querySelectorAll("[data-card]").forEach(function (a) {
    a.addEventListener("click", function () { sel.value = a.getAttribute("data-card"); redraw(); });
  });
  save.addEventListener("click", function () {
    var t = current(); if (!t) return;
    var file = "fantasy-glass-ui-" + (t.f + "-" + t.n).toLowerCase().replace(/[^a-z0-9]+/g, "-").replace(/^-|-$/g, "") + ".png";
    cv.toBlob(function (b) {
      if (!b) return;
      var u = URL.createObjectURL(b), a = document.createElement("a");
      a.href = u; a.download = file; document.body.appendChild(a); a.click(); a.remove();
      setTimeout(function () { URL.revokeObjectURL(u); }, 4000);
    }, "image/png");
  });
  var first = document.querySelector('.tom:not([hidden]) [data-card]');
  if (first) sel.value = first.getAttribute("data-card");
  FG.ready(redraw);
})();

// (14.0) The theme contest: this month's prompt is the reader's month, as with the theme of the month.
(function () {
  var all = document.querySelectorAll(".contest-prompt");
  if (!all.length) return;
  var m = ("0" + (new Date().getMonth() + 1)).slice(-2), mine = document.querySelector('.contest-prompt[data-m="' + m + '"]');
  if (mine) all.forEach(function (p) { p.hidden = p !== mine; });
})();
