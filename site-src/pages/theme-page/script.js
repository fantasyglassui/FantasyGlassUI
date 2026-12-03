// A theme's own page (14.5): copy the command and the code, wear the theme on the site, and its image card, drawn on a
// canvas from the theme's colors and saved as a PNG (the same card as the gallery's; nothing leaves the browser).
(function () {
  "use strict";
  var FG = window.FG, L = FG.L;
  document.querySelectorAll("[data-copy]").forEach(function (b) {
    var label = b.textContent;
    b.addEventListener("click", function () {
      var el = document.getElementById(b.getAttribute("data-copy")); if (!el) return;
      var text = el.value != null && el.tagName === "INPUT" ? el.value : el.textContent;
      FG.copy(text, function (ok) {
        if (!ok && el.select) el.select();
        b.textContent = ok ? L("Copied") : L("Select the code and copy it");
        setTimeout(function () { b.textContent = label; }, 2000);
      });
    });
  });
  document.querySelectorAll("[data-wear]").forEach(function (b) {
    b.addEventListener("click", function () { try { FG.wear(JSON.parse(b.getAttribute("data-wear"))); } catch (e) {} });
  });

  var cv = document.getElementById("tp-card"), save = document.getElementById("tp-save");
  if (!cv || !cv.getContext) return;
  var t;
  try { t = JSON.parse(cv.getAttribute("data-theme")); } catch (e) { return; }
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
  function draw() {
    var c = cv.getContext("2d"), W = cv.width, H = cv.height, tx = t.tx || "#eef0f6";
    var disp = "'Marcellus FG', Georgia, serif", body = "'Source Sans 3', system-ui, sans-serif";
    c.clearRect(0, 0, W, H);
    c.fillStyle = "#0d0f14"; c.fillRect(0, 0, W, H);
    cutPath(c, 24, 24, W - 48, H - 48, 34, t.f);
    c.save(); c.clip();
    c.fillStyle = t.bg; c.fillRect(0, 0, W, H);
    if (t.f === "Glass") {
      var g = c.createLinearGradient(0, 0, 0, H); g.addColorStop(0, rgba("#ffffff", 0.14)); g.addColorStop(0.35, rgba("#ffffff", 0.02)); g.addColorStop(1, rgba("#000000", 0.25));
      c.fillStyle = g; c.fillRect(0, 0, W, H);
    } else if (t.f === "Celestial") {
      var h = c.createLinearGradient(0, H, 0, 0); h.addColorStop(0, rgba(t.ac, 0.22)); h.addColorStop(0.5, rgba(t.ac, 0)); c.fillStyle = h; c.fillRect(0, 0, W, H);
      var seed = 7; var rnd = function () { seed = (seed * 9301 + 49297) % 233280; return seed / 233280; };
      for (var i = 0; i < 140; i++) { c.fillStyle = rgba(i % 9 ? tx : t.ac, 0.25 + rnd() * 0.6); var r = rnd() < 0.9 ? 1.2 : 2.4; c.beginPath(); c.arc(rnd() * W, rnd() * H, r, 0, 7); c.fill(); }
    } else {
      c.strokeStyle = rgba("#ffffff", 0.025); c.lineWidth = 2;
      for (var x = -H; x < W; x += 6) { c.beginPath(); c.moveTo(x, 0); c.lineTo(x + H, H); c.stroke(); }
    }
    c.restore();
    cutPath(c, 24, 24, W - 48, H - 48, 34, t.f); c.lineWidth = 4; c.strokeStyle = t.bd; c.stroke();
    cutPath(c, 36, 36, W - 72, H - 72, 26, t.f); c.lineWidth = 1.5; c.strokeStyle = rgba(t.ac, 0.45); c.stroke();
    diamond(c, 118, 132, 40, rgba(t.ac, 0.25), t.bd);
    diamond(c, 118, 132, 18, t.ac, t.ac);
    c.textBaseline = "alphabetic"; c.fillStyle = t.ac; c.font = "64px " + disp;
    c.fillText(t.n, 186, 156, W - 240);
    c.fillStyle = tx; c.font = "600 30px " + body;
    var d = t.d ? L(t.d) : "";
    c.fillText(L(t.f) + (d ? " · " + d : ""), 186, 204, W - 240);
    [[L("Panel"), t.bg], [L("Rim"), t.bd], [L("Accent"), t.ac]].forEach(function (r, i) {
      var x = 96 + i * 340, y = 292;
      cutPath(c, x, y, 120, 120, 14, t.f); c.fillStyle = r[1]; c.fill(); c.lineWidth = 3; c.strokeStyle = rgba(tx, 0.7); c.stroke();
      c.fillStyle = tx; c.font = "600 30px " + body; c.fillText(r[0], x + 140, y + 52, 180);
      c.font = "26px 'JetBrains Mono', ui-monospace, monospace"; c.fillStyle = rgba(tx, 0.8); c.fillText(r[1].toUpperCase(), x + 140, y + 94);
    });
    c.fillStyle = rgba(tx, 0.85); c.font = "600 26px " + body; c.fillText("Fantasy Glass UI", 96, 540);
    c.font = "24px " + body; c.fillStyle = rgba(tx, 0.7);
    c.textAlign = "right"; c.fillText("fantasyglassui.com", W - 96, 540); c.textAlign = "left";
    c.fillStyle = t.ac; c.fillRect(96, 556, 220, 5);
  }
  function redraw() {
    draw();
    if (document.fonts && document.fonts.load) Promise.all([document.fonts.load("64px 'Marcellus FG'"), document.fonts.load("600 30px 'Source Sans 3'")]).then(draw, function () {});
  }
  if (save) save.addEventListener("click", function () {
    var file = "fantasy-glass-ui-" + (t.f + "-" + t.n).toLowerCase().replace(/[^a-z0-9]+/g, "-").replace(/^-|-$/g, "") + ".png";
    cv.toBlob(function (b) {
      if (!b) return;
      var u = URL.createObjectURL(b), a = document.createElement("a");
      a.href = u; a.download = file; document.body.appendChild(a); a.click(); a.remove();
      setTimeout(function () { URL.revokeObjectURL(u); }, 4000);
    }, "image/png");
  });
  FG.ready(redraw);
})();
