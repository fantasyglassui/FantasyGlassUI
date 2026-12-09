// (15.0) The settings builder: a theme and the switches, drawn from the data body.py put in the page, and the profile
// string (SUI1!, the add-on's own format: Profiles.lua) made as you choose. Only the theme and the switches changed from
// how they come go in the code. The choices are kept in the address (#t=FROSTED&on=a,b&off=c), so a link brings them back.
(function () {
  "use strict";
  var FG = window.FG, $ = FG.$, esc = FG.esc, L = FG.L, F = FG.F;
  var el = $("sb-data"); if (!el) return;
  var D = JSON.parse(el.textContent), want = {}, theme = D.defaultTheme, DEF = {}, THEME = {};
  D.sections.forEach(function (s) { s.items.forEach(function (it) { DEF[it.k] = it.on; }); });
  D.themes.forEach(function (t) { THEME[t.key] = t; });

  // the same encoding as Encode in Profiles.lua: T/F, N<n>;, S<bytes>:text, { key value ... } with the keys sorted
  function bytes(s) { return unescape(encodeURIComponent(s)).length; }
  function enc(v) {
    if (v === true) return "T";
    if (v === false) return "F";
    if (typeof v === "number") return "N" + String(v) + ";";
    if (typeof v === "string") return "S" + bytes(v) + ":" + v;
    return "{" + Object.keys(v).sort().map(function (k) { return enc(k) + enc(v[k]); }).join("") + "}";
  }
  function changed() { return Object.keys(want).filter(function (k) { return k in DEF && want[k] !== DEF[k]; }).sort(); }
  function code() {
    var t = {}, th = THEME[theme];
    changed().forEach(function (k) { t[k] = want[k]; });
    if (th && (theme !== D.defaultTheme || Object.keys(t).length)) { t.theme = th.key; if (th.acc) t.accent = th.acc; }
    return D.header + enc(t);
  }
  function on(k) { return k in want ? want[k] : DEF[k]; }

  // ---- the address keeps the choices --------------------------------------------------------------------------------
  function readHash() {
    var h = location.hash.slice(1); if (!h) return;
    h.split("&").forEach(function (part) {
      var kv = part.split("="), v = decodeURIComponent(kv[1] || "");
      if (kv[0] === "t" && THEME[v]) theme = v;
      if (kv[0] === "on" || kv[0] === "off") v.split(",").forEach(function (k) { if (k in DEF) want[k] = kv[0] === "on"; });
    });
  }
  function hash() {
    var c = changed(), ons = c.filter(function (k) { return want[k]; }), offs = c.filter(function (k) { return !want[k]; }), p = [];
    if (theme !== D.defaultTheme) p.push("t=" + theme);
    if (ons.length) p.push("on=" + ons.join(","));
    if (offs.length) p.push("off=" + offs.join(","));
    return p.join("&");
  }

  // ---- drawing ------------------------------------------------------------------------------------------------------
  function slug(t) { return "sb-" + t.toLowerCase().replace(/[^a-z0-9]+/g, "-").replace(/^-|-$/g, ""); }
  function drawThemes() {
    var sel = $("sb-theme"), fams = {}, html = "";
    D.themes.forEach(function (t) { (fams[t.f] = fams[t.f] || []).push(t); });
    Object.keys(fams).forEach(function (f) {
      html += '<optgroup label="' + esc(L(f)) + '">' + fams[f].map(function (t) {
        return '<option value="' + esc(t.key) + '"' + (t.key === theme ? " selected" : "") + ">" + esc(t.n) + "</option>";
      }).join("") + "</optgroup>";
    });
    sel.innerHTML = html;
  }
  function swatch() {
    var t = THEME[theme], s = $("sb-swatch"); if (!t || !s) return;
    s.style.setProperty("--p", t.bg); s.style.setProperty("--r", t.bd); s.style.setProperty("--a", t.ac); s.style.setProperty("--x", t.tx);
    $("sb-swatch-name").textContent = t.n;
  }
  function drawSwitches() {
    var q = $("sb-q").value.trim().toLowerCase(), only = $("sb-changed").checked, html = "", shown = 0;
    D.sections.forEach(function (s) {
      var rows = s.items.filter(function (it) {
        if (only && on(it.k) === it.on) return false;
        return !q || (L(it.l) + " " + L(it.d) + " " + it.l + " " + it.k).toLowerCase().indexOf(q) >= 0;
      });
      if (!rows.length) return;
      shown += rows.length;
      var n = s.items.filter(function (it) { return on(it.k) !== it.on; }).length;
      html += '<details class="sb-sec card"' + (q || only ? " open" : "") + ' id="' + slug(s.t) + '"><summary><b>' + esc(L(s.t)) + "</b>" +
        (n ? ' <span class="sb-n">' + esc(F("%d changed", n)) + "</span>" : "") + "</summary>" +
        '<p class="sb-all"><button type="button" class="chip" data-all="on" data-s="' + esc(s.t) + '">' + esc(L("All on")) + '</button> ' +
        '<button type="button" class="chip" data-all="off" data-s="' + esc(s.t) + '">' + esc(L("All off")) + '</button> ' +
        '<button type="button" class="chip" data-all="def" data-s="' + esc(s.t) + '">' + esc(L("As it comes")) + "</button></p><ul>" +
        rows.map(function (it) {
          var id = "sb-k-" + it.k;
          return '<li' + (on(it.k) !== it.on ? ' class="mine"' : "") + '><input type="checkbox" id="' + id + '" data-k="' + esc(it.k) + '"' + (on(it.k) ? " checked" : "") +
            '><label for="' + id + '"><b>' + esc(L(it.l)) + "</b><span>" + esc(L(it.d)) + "</span></label></li>";
        }).join("") + "</ul></details>";
    });
    $("sb-secs").innerHTML = html || '<p class="placeholder">' + esc(L("No switch matches that.")) + "</p>";
    $("sb-count").textContent = F("%d switches", shown);
  }
  function out() {
    var c = changed(), h = hash();
    $("sb-code").value = code();
    $("sb-sum").textContent = F("Theme: %s. Switches changed: %d.", (THEME[theme] || {}).n || "", c.length);
    $("sb-link").href = location.pathname + (h ? "#" + h : "");
    try { history.replaceState(null, "", location.pathname + location.search + (h ? "#" + h : "")); } catch (e) {}
  }
  function all() { swatch(); drawSwitches(); out(); }

  FG.ready(function () {
    readHash(); drawThemes(); all();
    $("sb-theme").addEventListener("change", function () { theme = this.value; swatch(); out(); });
    $("sb-q").addEventListener("input", drawSwitches);
    $("sb-changed").addEventListener("change", drawSwitches);
    $("sb-secs").addEventListener("change", function (e) {
      var k = e.target.getAttribute("data-k"); if (!k) return;
      want[k] = e.target.checked;
      if (want[k] === DEF[k]) delete want[k];
      e.target.closest("li").classList.toggle("mine", k in want);
      out();
    });
    $("sb-secs").addEventListener("click", function (e) {
      var b = e.target.closest("[data-all]"); if (!b) return;
      var s = D.sections.filter(function (x) { return x.t === b.getAttribute("data-s"); })[0]; if (!s) return;
      s.items.forEach(function (it) {
        var v = b.getAttribute("data-all") === "def" ? it.on : b.getAttribute("data-all") === "on";
        if (v === it.on) delete want[it.k]; else want[it.k] = v;
      });
      var openNow = {}; document.querySelectorAll(".sb-sec[open]").forEach(function (d) { openNow[d.id] = true; });
      drawSwitches(); Object.keys(openNow).forEach(function (id) { var d = $(id); if (d) d.open = true; });
      out();
    });
    $("sb-copy").addEventListener("click", function () { var b = this; FG.copy($("sb-code").value, function () { b.textContent = L("Copied"); setTimeout(function () { b.textContent = L("Copy the code"); }, 1600); }); });
    $("sb-reset").addEventListener("click", function () { want = {}; theme = D.defaultTheme; $("sb-q").value = ""; $("sb-changed").checked = false; drawThemes(); all(); });
  });
})();
