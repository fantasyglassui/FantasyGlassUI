// Changelog: a search through every release; "/" puts the cursor in it.
(function () {
  "use strict";
  var q = document.getElementById("q"), none = document.getElementById("none");
  if (!q) return;
  var secs = [].slice.call(document.querySelectorAll(".ver")), chips = {};
  [].forEach.call(document.querySelectorAll("nav.jump a"), function (a) { chips[a.getAttribute("href").slice(1)] = a; });
  secs.forEach(function (s) { [].forEach.call(s.querySelectorAll("li, p"), function (e) { e.dataset.html = e.innerHTML; }); });
  function esc(t) { return t.replace(/[.*+?^${}()|[\]\\]/g, "\\$&"); }
  function mark(e, re) {                       // highlight in the text only, never inside a tag
    e.innerHTML = e.dataset.html.replace(/(<[^>]+>)|([^<]+)/g, function (m, tag, txt) { return tag || txt.replace(re, "<mark>$&</mark>"); });
  }
  var timer;
  function run() {
    var t = q.value.trim().toLowerCase(), re = t && new RegExp(esc(t), "gi"), any = false;
    secs.forEach(function (s) {
      var hit = !t || s.dataset.v.indexOf(t) === 0, own;
      [].forEach.call(s.querySelectorAll("li, p"), function (e) {
        own = !t || e.textContent.toLowerCase().indexOf(t) >= 0;
        if (t && own) hit = true;
        e.innerHTML = e.dataset.html; if (t && own) mark(e, re);
      });
      var box = s.querySelector("div");
      [].forEach.call(box.querySelectorAll(":scope > ul > li, :scope > p"), function (e) {
        e.hidden = !!t && s.dataset.v.indexOf(t) !== 0 && e.textContent.toLowerCase().indexOf(t) < 0;
      });
      [].forEach.call(box.querySelectorAll(":scope > h3"), function (h) {        // a subhead with nothing left under it goes too
        var n = h.nextElementSibling, keep = false;
        while (n && n.tagName !== "H3") { if (!n.hidden && (n.tagName !== "UL" || n.querySelector(":scope > li:not([hidden])"))) keep = true; n = n.nextElementSibling; }
        h.hidden = !!t && !keep;
      });
      [].forEach.call(box.querySelectorAll(":scope > ul"), function (u) { u.hidden = !!t && !u.querySelector(":scope > li:not([hidden])"); });
      s.hidden = !hit; if (hit) any = true;
      var ch = chips[s.id]; if (ch) ch.classList.toggle("gone", !hit);
    });
    none.hidden = any;
  }
  q.addEventListener("input", function () { clearTimeout(timer); timer = setTimeout(run, 120); });
  addEventListener("keydown", function (e) {
    if (e.key === "/" && document.activeElement !== q && !/^(INPUT|TEXTAREA|SELECT)$/.test(document.activeElement.tagName)) { e.preventDefault(); q.focus(); }
  });
})();

// (15.0) Compare two versions: every release after "From", up to and including "To" (either order), kept in the
// address (#compare=14.0.0..14.5.0), with how many releases and changes that is. The search works inside it.
(function () {
  "use strict";
  var FG = window.FG, form = document.getElementById("cmp");
  if (!form) return;
  form.hidden = false;
  var from = document.getElementById("cmp-from"), to = document.getElementById("cmp-to"), all = document.getElementById("cmp-all"), sum = document.getElementById("cmp-sum");
  var secs = [].slice.call(document.querySelectorAll(".ver:not(.pending)")), order = secs.map(function (s) { return s.getAttribute("data-v"); });
  var chips = {};
  [].forEach.call(document.querySelectorAll("nav.jump a"), function (a) { chips[a.getAttribute("href").slice(1)] = a; });
  function clear() {
    secs.forEach(function (s) { s.classList.remove("cmp-out"); var c = chips[s.id]; if (c) c.classList.remove("cmp-out"); });
    document.querySelectorAll(".ver.pending").forEach(function (s) { s.classList.remove("cmp-out"); });
    sum.textContent = ""; all.hidden = true;
  }
  function run(a, b, keep) {
    var i = order.indexOf(a), j = order.indexOf(b);
    if (i < 0 || j < 0) { clear(); return; }
    if (j > i) { var t = i; i = j; j = t; var v = a; a = b; b = v; }       // (i: the older one, further down the page)
    from.value = a; to.value = b;
    if (i === j) { clear(); sum.textContent = FG.L("Pick two different versions."); return; }
    var n = 0, changes = 0;
    secs.forEach(function (s, k) {
      var inside = k >= j && k < i;
      s.classList.toggle("cmp-out", !inside);
      var c = chips[s.id]; if (c) c.classList.toggle("cmp-out", !inside);
      if (inside) { n++; changes += s.querySelectorAll("div > ul > li").length; }
    });
    document.querySelectorAll(".ver.pending").forEach(function (s) { s.classList.add("cmp-out"); });
    sum.textContent = FG.F("From %s to %s: %d releases, %d changes.", a, b, n, changes);
    all.hidden = false;
    if (!keep) try { history.replaceState(null, "", "#compare=" + a + ".." + b); } catch (e) {}
  }
  form.addEventListener("submit", function (e) { e.preventDefault(); run(from.value, to.value); });
  all.addEventListener("click", function () { clear(); try { history.replaceState(null, "", location.pathname); } catch (e) {} });
  var m = /^#compare=([\w.-]+)\.\.([\w.-]+)$/.exec(location.hash);
  if (m) FG.ready(function () { run(m[1], m[2], true); form.scrollIntoView(); });
})();

// (15.5, idea 192) The changes to one switch: /changelog/#feature=<key> (the Features page's "Changed in" links) shows
// only the lines that name it, with a link back to the switch on the Features page.
(function () {
  "use strict";
  var FG = window.FG, box = document.getElementById("feat-only");
  if (!box) return;
  function run() {
    var m = /^#feature=([A-Za-z0-9_]+)$/.exec(location.hash), secs = [].slice.call(document.querySelectorAll(".ver"));
    if (!m) { if (!box.hidden) { box.hidden = true; secs.forEach(function (s) { s.classList.remove("fo-out"); s.querySelectorAll(".fo-out").forEach(function (e) { e.classList.remove("fo-out"); }); }); } return; }
    var key = m[1], sel = 'a.to[href$="#k-' + key + '"]', label = "", n = 0;
    secs.forEach(function (s) {
      var box2 = s.querySelector("div"), any = false;
      if (!box2) return;
      [].forEach.call(box2.querySelectorAll(":scope > ul > li, :scope > p, :scope > h3, :scope > ul"), function (e) {
        var hit = e.tagName !== "H3" && e.tagName !== "UL" && !!e.querySelector(sel);
        if (hit) { any = true; if (!label) label = e.querySelector(sel).textContent; }
        if (e.tagName === "UL") return;
        e.classList.toggle("fo-out", !hit);
      });
      [].forEach.call(box2.querySelectorAll(":scope > ul"), function (u) { u.classList.toggle("fo-out", !u.querySelector(":scope > li:not(.fo-out)")); });
      s.classList.toggle("fo-out", !any); if (any) n++;
    });
    var see = FG.url("features/") + "#k-" + key;
    box.innerHTML = FG.esc(FG.F(box.getAttribute("data-fmt"), label || key, n)) + ' <a href="' + see + '">' + FG.esc(box.getAttribute("data-see")) +
      '</a> <button type="button" class="btn line small" id="feat-all">' + FG.esc(box.getAttribute("data-all")) + "</button>";
    box.hidden = false;
    document.getElementById("feat-all").addEventListener("click", function () { try { history.replaceState(null, "", location.pathname); } catch (e) {} run(); });
  }
  addEventListener("hashchange", run);
  if (/^#feature=/.test(location.hash)) FG.ready(function () { run(); box.scrollIntoView(); });
})();
