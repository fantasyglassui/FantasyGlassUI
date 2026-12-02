// Themes: the gallery, the chosen theme, wearing one on the site, and the theme maker (moved from the old long page).
// (14.0) One search across the families, a Seasonal group, the themes arranged by the color of their accent, and
// two themes side by side.
// Links: /themes/?theme=celestial-polaris opens a theme (&vs=glass-frost puts a second beside it),
// /themes/?code=SUIT1!...#maker opens a made one.
(function () {
  "use strict";
  var FG = window.FG, $ = FG.$, esc = FG.esc, L = FG.L, F = FG.F, reduce = FG.reduce;
  var THEMES = window.FG_THEMES || [];
  var fam = "All", chosenIdx = 0, query = "", byColor = false, vsA = -1, vsB = -1, picking = false;
  // (14.0) the holiday themes, by name: the Seasonal group, as in the game's picker
  var SEASON = { "Love is in the Air": 1, "Darkmoon Faire": 1, "Hallow's End": 1, "Winter Veil": 1, "Brewfest": 1, "Lunar Festival": 1, "Midsummer": 1 };
  // (14.0) a theme's color group, from its accent: the same sum as hue_group in tests/theme_quality.py
  var HUES = ["Red", "Orange", "Golden", "Green", "Teal", "Blue", "Violet", "Pink", "Neutral", "Class color"];
  function hueOf(t) {
    if (!t.ac) return "Class color";
    var n = parseInt(t.ac.slice(1), 16), r = (n >> 16) / 255, g = ((n >> 8) & 255) / 255, b = (n & 255) / 255;
    var mx = Math.max(r, g, b), mn = Math.min(r, g, b), d = mx - mn, l = (mx + mn) / 2;
    var sat = d === 0 ? 0 : (l <= 0.5 ? d / (mx + mn) : d / (2 - mx - mn));
    if (sat < 0.25 || d < 0.15) return "Neutral";
    var h = mx === r ? ((g - b) / d) % 6 : mx === g ? (b - r) / d + 2 : (r - g) / d + 4;
    h *= 60; if (h < 0) h += 360;
    var lim = [[15, "Red"], [35, "Orange"], [55, "Golden"], [150, "Green"], [195, "Teal"], [245, "Blue"], [290, "Violet"], [340, "Pink"], [361, "Red"]];
    for (var i = 0; i < lim.length; i++) if (h < lim[i][0]) return lim[i][1];
    return "Red";
  }
  function hueWord(k) { return { Red: L("Red"), Orange: L("Orange"), Golden: L("Golden"), Green: L("Green"), Teal: L("Teal"), Blue: L("Blue"), Violet: L("Violet"), Pink: L("Pink"), Neutral: L("Neutral"), "Class color": L("Class color") }[k]; }
  // how far apart two colors are in brightness (the 1 to 21 the add-on's own themes are measured by)
  function lum(hex) { var n = parseInt(hex.slice(1), 16); return [n >> 16, (n >> 8) & 255, n & 255].map(function (v) { v /= 255; return v <= 0.03928 ? v / 12.92 : Math.pow((v + 0.055) / 1.055, 2.4); }).reduce(function (a, v, i) { return a + v * [0.2126, 0.7152, 0.0722][i]; }, 0); }
  function contrast(a, b) { var x = lum(a), y = lum(b); return (Math.max(x, y) + 0.05) / (Math.min(x, y) + 0.05); }
  var CLASS = "linear-gradient(135deg,#c79c6e,#f58cba,#abd473,#3fc7eb,#8787ed,#fff569,#ff7d0a,#0070de)";
  function pane(t) {
    var bg = t.bg || "#151a2c", bd = t.bd || "#4a4f63", ac = t.ac || "#f0c66b", tx = t.tx || "#e7e9f4";
    var ground, extra = "";
    if (t.f === "Glass") ground = "background:linear-gradient(160deg,#2c4a6e,#5b3a64 55%,#1d2b3b);";
    else ground = "background:" + bg + ";";
    var face;
    if (!t.bg) face = "background:" + CLASS + ";";
    else if (t.f === "Glass") face = "background:linear-gradient(180deg," + hexA(tx, .14) + "," + hexA(bg, .55) + " 30%," + hexA(bg, .72) + ");box-shadow:inset 0 1px 0 " + hexA("#ffffff", .55) + ",inset 0 0 0 1px " + hexA(bd, .8) + ";";
    else if (t.f === "Celestial") face = "background:radial-gradient(1px 1px at 20% 30%," + tx + ",transparent),radial-gradient(1px 1px at 70% 20%," + tx + ",transparent),radial-gradient(1.5px 1.5px at 85% 60%," + ac + ",transparent),radial-gradient(1px 1px at 40% 75%," + tx + ",transparent),linear-gradient(0deg," + hexA(ac, .22) + "," + bg + " 45%," + shade(bg, -.4) + ");box-shadow:inset 0 0 0 1px " + hexA(bd, .9) + ";";
    else face = "background:repeating-linear-gradient(45deg," + hexA("#ffffff", .025) + " 0 2px,transparent 2px 5px)," + bg + ";box-shadow:inset 0 0 0 1px " + bd + ",inset 0 0 0 2px #000;";
    if (t.f === "Fantasy" && t.bg) extra = '<span style="position:absolute;top:4px;left:4px;width:8px;height:8px;border-top:2px solid ' + ac + ';border-left:2px solid ' + ac + '"></span><span style="position:absolute;bottom:4px;right:4px;width:8px;height:8px;border-bottom:2px solid ' + ac + ';border-right:2px solid ' + ac + '"></span>';
    return '<div class="mini cut" style="' + ground + '"><div class="pane" style="' + face + 'color:' + tx + '"><b style="color:' + ac + '">' + esc(t.n) + '</b><i style="background:' + ac + ';box-shadow:0 0 8px ' + ac + '"></i><u style="background:' + tx + '"></u></div>' + extra + "</div>";
  }
  function hexA(hex, a) { var n = parseInt(hex.slice(1), 16); return "rgba(" + (n >> 16) + "," + ((n >> 8) & 255) + "," + (n & 255) + "," + a + ")"; }
  function shade(hex, f) { var n = parseInt(hex.slice(1), 16), r = n >> 16, g = (n >> 8) & 255, b = n & 255; var k = 1 + f; return "rgb(" + Math.round(r * k) + "," + Math.round(g * k) + "," + Math.round(b * k) + ")"; }
  var themesAll = false, PER = (window.matchMedia && window.matchMedia("(max-width: 600px)").matches) ? 4 : 6;
  function matches(t) {
    if (fam === "Seasonal" ? !SEASON[t.n] : (fam !== "All" && t.f !== fam)) return false;
    if (!query) return true;
    var h = hueOf(t);
    var hay = [t.n, t.d || "", L(t.d || ""), t.f, L(t.f), h, hueWord(h), SEASON[t.n] ? "Seasonal " + L("Seasonal") : ""].join(" ").toLowerCase();
    return query.split(/\s+/).every(function (w) { return hay.indexOf(w) !== -1; });
  }
  function whole() { return themesAll || fam !== "All" || query || byColor; }       // (not just a row from each family)
  function list() {
    var seen = {};
    return THEMES.map(function (t, i) { return { t: t, i: i }; }).filter(function (e) {
      if (!matches(e.t)) return false;
      if (whole()) return true;
      seen[e.t.f] = (seen[e.t.f] || 0) + 1;                     // a row from each family to start
      return seen[e.t.f] <= PER || e.i === chosenIdx;
    });
  }
  function drawChosen() {
    var t = THEMES[chosenIdx]; if (!t) return;
    var about = { Glass: "See-through panes with soft shadows and a bright top edge.", Fantasy: "Solid panels with a dark rim, a grain and gold corner ornaments.", Celestial: "A moving night sky with twinkling stars, a breathing horizon and now and then a shooting star." }[t.f];
    var d = t.d ? L(t.d) : "";
    $("chosen").innerHTML = pane(t) + '<div><div class="eyebrow">' + esc(L(t.f)) + '</div><h3>' + esc(t.n) + '</h3><p>' + esc(d ? d.charAt(0).toUpperCase() + d.slice(1) + ". " : "") + esc(L(about)) + '</p><p>' + F("In the game: %s, then the %s row.", "<code>/fgui look</code>", esc(L(t.f))) + '</p>' +
      (t.bg ? '' : '<p>' + L("This one takes your class color, so it looks different for every class.") + '</p>') +
      '<div class="acts">' + (t.bg ? '<button class="btn" type="button" id="wear">' + L("Wear it on this page") + '</button><button class="btn line" type="button" id="tweak">' + L("Change its colors") + '</button><button class="btn line" type="button" id="tlink">' + L("Copy a link") + '</button>' : '') +
      '<button class="btn line" type="button" id="tvs">' + L("Compare") + '</button></div></div>';
  }
  function drawGallery() {
    var fams = ["All", "Glass", "Fantasy", "Celestial", "Seasonal"];
    $("tfilters").innerHTML = fams.map(function (f) {
      var n = f === "All" ? THEMES.length : THEMES.filter(function (t) { return f === "Seasonal" ? SEASON[t.n] : t.f === f; }).length;
      return '<button class="chip cut" type="button" data-f="' + f + '" aria-pressed="' + (f === fam) + '">' + esc(f === "Seasonal" ? L("Seasonal") : L(f)) + '<span>' + n + '</span></button>';
    }).join("");
    $("tgroup").innerHTML = '<button class="chip cut" type="button" data-g="0" aria-pressed="' + !byColor + '">' + esc(L("By family")) + '</button><button class="chip cut" type="button" data-g="1" aria-pressed="' + byColor + '">' + esc(L("By color")) + "</button>";
    function card(e) {
      var side = e.i === vsA || e.i === vsB;
      return '<button class="tcard' + (side ? " side" : "") + '" type="button" data-i="' + e.i + '" aria-pressed="' + (e.i === chosenIdx) + '">' + pane(e.t) + '<span class="tn">' + esc(e.t.n) + '</span><span class="td">' + esc(L(e.t.d || e.t.f)) + "</span></button>";
    }
    var shown = list(), html;
    if (!shown.length) html = '<p class="count">' + esc(F("No theme matches “%s”.", $("tsearch").value.trim())) + "</p>";
    else if (byColor) html = HUES.map(function (h) {
      var g = shown.filter(function (e) { return hueOf(e.t) === h; });
      return g.length ? '<section class="tgroup"><h3>' + esc(hueWord(h)) + " <small>" + g.length + '</small></h3><div class="gallery">' + g.map(card).join("") + "</div></section>" : "";
    }).join("");
    else html = '<div class="gallery">' + shown.map(card).join("") + "</div>";
    $("gallery").innerHTML = html;
    $("gallery").classList.toggle("picking", picking);
    $("tcount").textContent = shown.length < THEMES.length ? F("%d of %d themes", shown.length, THEMES.length) : F("%d themes", THEMES.length);
    $("tmore").hidden = !!whole();
    $("tmore").textContent = F("Show all %d themes", THEMES.length);
  }
  $("tfilters").addEventListener("click", function (ev) { var b = ev.target.closest("[data-f]"); if (!b) return; fam = b.getAttribute("data-f"); drawGallery(); });
  $("tgroup").addEventListener("click", function (ev) { var b = ev.target.closest("[data-g]"); if (!b) return; byColor = b.getAttribute("data-g") === "1"; drawGallery(); });
  // the search goes across every family: typing puts the family back to All (a family picked after that narrows it)
  $("tsearch").addEventListener("input", function () { var q = this.value.trim().toLowerCase(); if (q && !query) fam = "All"; query = q; drawGallery(); });
  // (14.0) two themes side by side: Compare keeps the chosen one, and the next one picked stands beside it
  function swatches(t) {
    if (!t.bg) return '<p class="vs-note">' + L("This one takes your class color, so it looks different for every class.") + "</p>";
    return '<ul class="sw">' + [["Panel", L("Panel"), t.bg], ["Rim", L("Rim"), t.bd], ["Accent", L("Accent"), t.ac], ["Lettering", L("Lettering"), t.tx]].map(function (r) {
      return '<li><i style="background:' + r[2] + '"></i><b>' + esc(r[1]) + "</b><code>" + r[2].toUpperCase() + "</code></li>";
    }).join("") + '</ul><p class="vs-note">' + esc(F("Words on the panel: %s:1", contrast(t.tx, t.bg).toFixed(1))) + "</p>";
  }
  function drawVs() {
    var box = $("vs"), a = THEMES[vsA], b = THEMES[vsB];
    box.hidden = !a; if (!a) return;
    function side(t, i) {
      return '<div class="vs-side">' + pane(t) + '<div class="eyebrow">' + esc(L(t.f)) + " · " + esc(hueWord(hueOf(t))) + "</div><h3>" + esc(t.n) + "</h3>" + (t.d ? '<p class="vs-d">' + esc(L(t.d)) + "</p>" : "") + swatches(t) +
        (t.bg ? '<button class="btn line small" type="button" data-wear="' + i + '">' + L("Wear it on this page") + "</button>" : "") + "</div>";
    }
    box.innerHTML = '<div class="vs-head"><h2>' + L("Side by side") + '</h2><button class="btn line small" type="button" id="vsstop">' + L("Stop comparing") + "</button></div>" +
      '<div class="vs-grid">' + side(a, vsA) + (b ? side(b, vsB) : '<div class="vs-side vs-empty"><p>' + L("Now pick a second theme from the list below.") + "</p></div>") + "</div>" +
      (b ? '<div class="acts"><button class="btn line small" type="button" id="vsnext">' + L("Pick another") + '</button><button class="btn line small" type="button" id="vslink">' + L("Copy a link to this pair") + "</button></div>" : "");
  }
  $("vs").addEventListener("click", function (ev) {
    var w = ev.target.closest("[data-wear]"), b;
    if (w) return wear(THEMES[+w.getAttribute("data-wear")]);
    if (ev.target.closest("#vsstop")) { vsA = vsB = -1; picking = false; drawVs(); drawGallery(); return; }
    if (ev.target.closest("#vsnext")) { vsB = -1; picking = true; drawVs(); drawGallery(); return; }
    b = ev.target.closest("#vslink");
    if (b) copyLink(b, pageUrl() + "?theme=" + slug(THEMES[vsA]) + "&vs=" + slug(THEMES[vsB]), "Copy a link to this pair");
  });
  $("chosen").addEventListener("click", function (ev) {
    if (!ev.target.closest("#tvs")) return;
    vsA = chosenIdx; vsB = -1; picking = true; drawVs(); drawGallery();
  });
  $("gallery").addEventListener("click", function (ev) {
    var b = ev.target.closest("[data-i]"); if (!b) return;
    if (picking && +b.getAttribute("data-i") !== vsA) {
      vsB = +b.getAttribute("data-i"); picking = false; drawVs(); drawGallery();
      $("vs").scrollIntoView({ behavior: reduce ? "auto" : "smooth", block: "start" }); return;
    }
    chosenIdx = +b.getAttribute("data-i"); drawChosen(); drawGallery();
    var c = $("chosen"); if (c.getBoundingClientRect().top < 60) c.scrollIntoView({ behavior: reduce ? "auto" : "smooth", block: "start" });
  });
  // wear a theme: the whole site takes its colors (and goes dark, as every theme is); site.js keeps it on every page
  function wear(t) { FG.wear(t); }
  $("chosen").addEventListener("click", function (ev) { if (ev.target.closest("#wear")) wear(THEMES[chosenIdx]); });
  // theme maker: three colors and a family, worked out the way the add-on's ThemeFromDef does it ----------
  var mk = { name: "My theme", f: "Celestial", panel: "#121a33", rim: "#5a6a9a", accent: "#f0c66b" };
  var STYLE = { Glass: "GLASS", Fantasy: "FANTASY", Celestial: "CELESTIAL" };
  function rgb01(hex) { var n = parseInt(hex.slice(1), 16); return [(n >> 16) / 255, ((n >> 8) & 255) / 255, (n & 255) / 255]; }
  function hex01(c) { return "#" + c.map(function (v) { var x = Math.round(Math.max(0, Math.min(1, v)) * 255).toString(16); return x.length < 2 ? "0" + x : x; }).join(""); }
  function lift(c, f, add) { return c.map(function (v) { return Math.min(1, v * f + add); }); }
  function makerTheme() {
    var p = rgb01(mk.panel), pale = (p[0] * .30 + p[1] * .59 + p[2] * .11) > .55, fan = mk.f === "Fantasy";
    var text = fan ? (pale ? [.12, .10, .08] : [.90, .87, .80]) : (pale ? [.08, .09, .11] : [.93, .95, .98]);
    var plate = pale ? lift(p, .82, 0) : (fan ? lift(p, 2.25, .01) : lift(p, 2.6, .02));
    return { f: mk.f, n: mk.name || "My theme", d: "", bg: mk.panel, bd: mk.rim, ac: mk.accent, tx: hex01(text), pl: hex01(plate) };
  }
  function cleanName(n) {
    n = String(n || "").replace(/[|:\u0000-\u001f]/g, "").trim();
    var enc = window.TextEncoder ? new TextEncoder() : null;
    while (enc && enc.encode(n).length > 24) n = n.slice(0, -1);     // the add-on keeps 24 bytes
    return n || "My theme";
  }
  // the add-on's share format: S<bytes>:text, N<number>; and { key value ... } with the keys sorted
  function encode(v) {
    if (typeof v === "number") return "N" + String(Math.round(v * 10000) / 10000) + ";";
    if (typeof v === "string") return "S" + (window.TextEncoder ? new TextEncoder().encode(v).length : v.length) + ":" + v;
    var keys = Array.isArray(v) ? v.map(function (_, i) { return i + 1; }) : Object.keys(v);
    keys.sort(function (a, b) { a = String(a); b = String(b); return a < b ? -1 : a > b ? 1 : 0; });
    return "{" + keys.map(function (k) { return encode(k) + encode(Array.isArray(v) ? v[k - 1] : v[k]); }).join("") + "}";
  }
  function decode(s) {
    var i = 0;
    function one() {
      var c = s.charAt(i), j, n;
      if (c === "T") { i++; return true; } if (c === "F") { i++; return false; }
      if (c === "N") { j = s.indexOf(";", i); n = parseFloat(s.slice(i + 1, j)); if (j < 0 || isNaN(n)) throw 0; i = j + 1; return n; }
      if (c === "S") {
        j = s.indexOf(":", i); n = parseInt(s.slice(i + 1, j), 10); if (j < 0 || isNaN(n)) throw 0;
        var bytes = new TextEncoder().encode(s.slice(j + 1)), str = new TextDecoder().decode(bytes.slice(0, n));
        i = j + 1 + str.length; return str;
      }
      if (c === "{") { i++; var t = {}; while (s.charAt(i) !== "}") { if (i >= s.length) throw 0; var k = one(); t[k] = one(); } i++; return t; }
      throw 0;
    }
    var v = one(); if (i !== s.length) throw 0; return v;
  }
  function triple(t) { return t && typeof t[1] === "number" && typeof t[2] === "number" && typeof t[3] === "number" ? hex01([t[1], t[2], t[3]]) : null; }
  function makerCode() {
    var round = function (c) { return c.map(function (v) { return Math.round(v * 10000) / 10000; }); };
    return "SUIT1!" + encode({ name: cleanName(mk.name), panel: round(rgb01(mk.panel)), rim: round(rgb01(mk.rim)), accent: round(rgb01(mk.accent)), style: STYLE[mk.f] });
  }
  function drawMaker() {
    $("mkpane").innerHTML = pane(makerTheme());
    $("mkfam").innerHTML = ["Glass", "Fantasy", "Celestial"].map(function (f) { return '<button class="chip cut" type="button" data-mf="' + f + '" aria-pressed="' + (f === mk.f) + '">' + L(f) + "</button>"; }).join("");
    ["panel", "rim", "accent"].forEach(function (k) { $("mk" + k).value = mk[k]; $("mk" + k + "hex").textContent = mk[k].toUpperCase(); });
    $("mkcode").value = makerCode();
    // (14.0) the two numbers the add-on's own themes are held to: words 7:1, rim 2.5:1 (see the gallery's guide)
    var mt = makerTheme(), cw = contrast(mt.tx, mt.bg), cr = contrast(mt.bd, mt.bg), low = cw < 7 || cr < 2.5;
    $("mkcheck").innerHTML = esc(F("Words on the panel: %s:1", cw.toFixed(1))) + " · " + esc(F("Rim against the panel: %s:1", cr.toFixed(1))) +
      (low ? '<b class="low">' + esc(L("Hard to read: our own themes keep words at 7:1 and the rim at 2.5:1 or more.")) + "</b>" : "");
    $("mkcheck").classList.toggle("low", low);
  }
  ["panel", "rim", "accent"].forEach(function (k) { $("mk" + k).addEventListener("input", function () { mk[k] = this.value; drawMaker(); }); });
  $("mkname").addEventListener("input", function () { mk.name = this.value; drawMaker(); });
  $("mkfam").addEventListener("click", function (ev) { var b = ev.target.closest("[data-mf]"); if (!b) return; mk.f = b.getAttribute("data-mf"); drawMaker(); });
  $("mkwear").addEventListener("click", function () { var t = makerTheme(); t.n = cleanName(mk.name); wear(t); });
  $("mkrandom").addEventListener("click", function () {
    var h = Math.random() * 360, hsl = function (h, s, l) { var c = document.createElement("canvas").getContext("2d"); c.fillStyle = "hsl(" + h + "," + s + "%," + l + "%)"; return c.fillStyle; };
    mk.panel = hsl(h, 30 + Math.random() * 30, 6 + Math.random() * 8); mk.rim = hsl(h + (Math.random() * 40 - 20), 25 + Math.random() * 30, 35 + Math.random() * 20);
    mk.accent = hsl(h + 120 + Math.random() * 120, 70 + Math.random() * 25, 55 + Math.random() * 15);
    mk.f = ["Glass", "Fantasy", "Celestial"][Math.floor(Math.random() * 3)]; drawMaker();
  });
  $("mkcopy").addEventListener("click", function () {
    var b = this, code = makerCode();
    FG.copy(code, function (ok) { if (!ok) $("mkcode").select(); b.textContent = ok ? L("Copied") : L("Select the code and copy it"); setTimeout(function () { b.textContent = L("Copy the code"); }, 2000); });
  });
  function loadCode(txt) {
    var msg = $("mkinmsg");
    if (!txt) { msg.textContent = ""; return false; }
    try {
      if (txt.indexOf("SUIT1!") !== 0) throw 0;
      var d = decode(txt.slice(6)), p = triple(d.panel), r = triple(d.rim), a = triple(d.accent);
      if (!p || !r || !a) throw 0;
      mk.panel = p; mk.rim = r; mk.accent = a; mk.f = d.style === "FANTASY" ? "Fantasy" : d.style === "GLASS" ? "Glass" : "Celestial";
      mk.name = typeof d.name === "string" ? d.name : "My theme"; $("mkname").value = mk.name;
      drawMaker(); msg.textContent = L("Loaded. Change it as you like."); return true;
    } catch (e) { msg.textContent = L("That isn't a theme code (they start with SUIT1!)."); return false; }
  }
  $("mkin").addEventListener("input", function () { loadCode(this.value.trim()); });
  // links to a theme or to a made theme: fantasyglassui.com/themes/?theme=celestial-polaris, ?code=SUIT1!...#maker
  function slug(t) { return (t.f + "-" + t.n).toLowerCase().replace(/[^a-z0-9]+/g, "-").replace(/^-|-$/g, ""); }
  function pageUrl() { return FG.site.replace(/\/$/, "") + FG.url("themes/"); }
  function copyLink(btn, url, label) {
    FG.copy(url, function (ok) { btn.textContent = ok ? L("Link copied") : url; setTimeout(function () { btn.textContent = L(label); }, 2200); });
  }
  $("chosen").addEventListener("click", function (ev) {
    var b = ev.target.closest("#tlink"); if (!b) return;
    copyLink(b, pageUrl() + "?theme=" + slug(THEMES[chosenIdx]), "Copy a link");
  });
  $("mklink").addEventListener("click", function () { copyLink(this, pageUrl() + "?code=" + encodeURIComponent(makerCode()) + "#maker", "Copy a link to it"); });
  // "Change its colors" on the chosen theme starts the maker from it
  $("chosen").addEventListener("click", function (ev) {
    if (!ev.target.closest("#tweak")) return;
    var t = THEMES[chosenIdx]; if (!t.bg) return;
    mk = { name: cleanName(t.n + " (mine)"), f: t.f, panel: t.bg, rim: t.bd, accent: t.ac };
    $("mkname").value = mk.name; drawMaker();
    $("maker").scrollIntoView({ behavior: reduce ? "auto" : "smooth", block: "start" }); $("mkname").focus({ preventScroll: true });
  });
  drawMaker();
  for (var k = 0; k < THEMES.length; k++) if (THEMES[k].n === "Polaris") chosenIdx = k;
  try {                                  // a theme worn before 13.0 was kept by its name: wear it again by its colors
    var worn = localStorage.getItem("fg-wear");
    if (worn && worn.indexOf("custom:") !== 0) for (var j = 0; j < THEMES.length; j++) if (THEMES[j].f + ":" + THEMES[j].n === worn) { chosenIdx = j; wear(THEMES[j]); }
    var w = FG.worn(); if (w) for (var k2 = 0; k2 < THEMES.length; k2++) if (THEMES[k2].n === w.n && THEMES[k2].f === w.f) chosenIdx = k2;
  } catch (e) {}
  drawChosen(); drawGallery();

  (function openLink() {
    var q = location.search, m = /[?&]theme=([a-z0-9-]+)/.exec(q), c = /[?&]code=([^&#]+)/.exec(q), v = /[?&]vs=([a-z0-9-]+)/.exec(q), go = null;
    if (m) for (var i = 0; i < THEMES.length; i++) if (slug(THEMES[i]) === m[1]) { chosenIdx = i; fam = "All"; go = "themes"; }
    if (m && v && go) for (var n = 0; n < THEMES.length; n++) if (slug(THEMES[n]) === v[1] && n !== chosenIdx) { vsA = chosenIdx; vsB = n; drawVs(); }
    if (c) { var code = ""; try { code = decodeURIComponent(c[1]); } catch (e) {} if (code) { $("mkin").value = code; if (loadCode(code)) go = "maker"; } }
    if (go) { drawChosen(); drawGallery(); if (go === "maker") setTimeout(function () { var el = $(go); if (el) el.scrollIntoView({ block: "start" }); }, 60); }
  })();
  $("tmore").addEventListener("click", function () { themesAll = true; drawGallery(); });
  FG.ready(function () { drawChosen(); drawGallery(); drawMaker(); drawVs(); });
})();
