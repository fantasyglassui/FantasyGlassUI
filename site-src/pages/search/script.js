// (15.5, idea 191) Search the whole site, in the browser: the entries the build wrote into the page (#sidx), and every
// switch and command from /features.json. Each word typed must be found in an entry's title or text; a title match
// comes first. The words are kept in the address (?q=...).
(function () {
  "use strict";
  var FG = window.FG, $ = FG.$, esc = FG.esc, L = FG.L;
  var input = $("sq"), list = $("slist"), count = $("scount"), more = $("smore");
  if (!input || !list) return;
  var ALL = [], kind = "all", shown = 40, PAGE = 40;
  try { ALL = JSON.parse($("sidx").textContent) || []; } catch (e) { ALL = []; }
  var NAMES = {}; try { NAMES = JSON.parse(list.getAttribute("data-kinds")) || {}; } catch (e) {}
  function fold(s) { return String(s || "").toLowerCase().normalize("NFD").replace(/[̀-ͯ]/g, ""); }
  ALL.forEach(function (e) { e.ft = fold(e.t); e.fx = fold(e.x); });
  function addFeatures(d) {
    (d.sections || []).forEach(function (s) {
      (s.items || []).forEach(function (it) {
        var t = L(it.label), x = L(it.desc || "") + " · " + L(s.title);
        ALL.push({ k: "switch", t: t, x: x, u: FG.url("features/") + "#k-" + it.key, ft: fold(t + " " + it.label + " " + it.key), fx: fold(x + " " + (it.desc || "")) });
      });
    });
    (d.commands || []).forEach(function (c) {
      var w = (c.cmd || "").split(/\s+/)[1] || "";
      ALL.push({ k: "command", t: c.cmd, x: L(c.desc || ""), u: FG.url("get-started/") + (w ? "#cmd=" + encodeURIComponent(w) : "#commands"), ft: fold(c.cmd), fx: fold(L(c.desc || "") + " " + (c.desc || "")) });
    });
  }
  function mark(text, words) {
    var t = esc(text);
    words.forEach(function (w) {
      if (!w) return;
      var f = fold(t), i = f.indexOf(esc(w));
      if (i >= 0 && t.length === f.length) t = t.slice(0, i) + "<mark>" + t.slice(i, i + esc(w).length) + "</mark>" + t.slice(i + esc(w).length);
    });
    return t;
  }
  function run(keepShown) {
    var q = input.value.trim(), words = fold(q).split(/\s+/).filter(Boolean);
    if (!keepShown) shown = PAGE;
    try { history.replaceState(null, "", q ? "?q=" + encodeURIComponent(q) : location.pathname); } catch (e) {}
    if (!words.length) { list.innerHTML = ""; more.hidden = true; count.textContent = count.getAttribute("data-start"); return; }
    var hits = [];
    ALL.forEach(function (e) {
      if (kind !== "all" && e.k !== kind) return;
      var score = 0;
      for (var i = 0; i < words.length; i++) {
        if (e.ft.indexOf(words[i]) >= 0) score += e.ft.indexOf(words[i]) === 0 ? 3 : 2;
        else if (e.fx.indexOf(words[i]) >= 0) score += 1;
        else return;
      }
      hits.push({ e: e, s: score });
    });
    hits.sort(function (a, b) { return b.s - a.s; });
    count.textContent = hits.length ? (hits.length === 1 ? count.getAttribute("data-one") : FG.F(count.getAttribute("data-many"), hits.length)) : count.getAttribute("data-none");
    list.innerHTML = hits.slice(0, shown).map(function (h) {
      var e = h.e;
      return '<li class="srch-hit"><span class="srch-k">' + esc(NAMES[e.k] || e.k) + '</span><a href="' + esc(e.u) + '">' + mark(e.t, words) + "</a>" +
        (e.x ? "<p>" + mark(e.x.length > 220 ? e.x.slice(0, 217) + "…" : e.x, words) + "</p>" : "") + "</li>";
    }).join("");
    more.hidden = hits.length <= shown;
  }
  var timer;
  input.addEventListener("input", function () { clearTimeout(timer); timer = setTimeout(run, 120); });
  $("sform").addEventListener("submit", function (ev) { ev.preventDefault(); run(); });
  more.addEventListener("click", function () { shown += PAGE; run(true); });
  $("skinds").addEventListener("click", function (ev) {
    var b = ev.target.closest("[data-k]"); if (!b) return;
    kind = b.getAttribute("data-k");
    [].forEach.call(this.querySelectorAll("[data-k]"), function (x) { x.setAttribute("aria-pressed", String(x === b)); });
    run();
  });
  var start = new URLSearchParams(location.search).get("q");
  if (start) input.value = start;
  fetch("/features.json").then(function (r) { if (!r.ok) throw 0; return r.json(); })
    .then(function (d) { FG.ready(function () { addFeatures(d); run(true); }); }, function () { FG.ready(function () { run(true); }); });
  // No focus on load: the first Tab must reach the skip link, as on every other page.
})();
